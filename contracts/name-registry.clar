;; title: name-registry
;; version: 1.0.0
;; summary: Censorship-resistant decentralized DNS alternative
;; description: Manages domain name registration, DNS records, subdomain delegation, and name resolution

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-domain-taken (err u101))
(define-constant err-domain-not-found (err u102))
(define-constant err-not-domain-owner (err u103))
(define-constant err-invalid-name (err u104))
(define-constant err-subdomain-not-found (err u105))
(define-constant err-record-not-found (err u106))
(define-constant err-transfer-failed (err u107))
(define-constant err-invalid-record-type (err u108))

(define-constant domain-registration-fee u1000000) ;; 1 STX
(define-constant subdomain-fee u100000) ;; 0.1 STX
(define-constant min-domain-length u3)
(define-constant max-domain-length u64)

;; data vars
(define-data-var total-domains-registered uint u0)
(define-data-var total-subdomains-created uint u0)
(define-data-var platform-fees-collected uint u0)

;; data maps
;; Main domain registry
(define-map domains
  { name: (string-ascii 64) }
  {
    owner: principal,
    registered-at: uint,
    expires-at: uint,
    transfer-locked: bool
  }
)

;; DNS records for domains
(define-map dns-records
  { domain: (string-ascii 64), record-type: (string-ascii 10) }
  {
    value: (string-ascii 256),
    ttl: uint,
    updated-at: uint
  }
)

;; Subdomain registry
(define-map subdomains
  { parent-domain: (string-ascii 64), subdomain: (string-ascii 64) }
  {
    owner: principal,
    created-at: uint,
    delegated: bool
  }
)

;; Domain transfer requests
(define-map transfer-requests
  { domain: (string-ascii 64) }
  {
    from: principal,
    to: principal,
    initiated-at: uint
  }
)

;; Domain name history for transparency
(define-map domain-history
  { domain: (string-ascii 64), version: uint }
  {
    owner: principal,
    action: (string-ascii 20),
    timestamp: uint
  }
)

;; public functions

;; Register a new domain
(define-public (register-domain (domain-name (string-ascii 64)))
  (let
    (
      (domain-length (len domain-name))
      (caller tx-sender)
    )
    (asserts! (>= domain-length min-domain-length) err-invalid-name)
    (asserts! (<= domain-length max-domain-length) err-invalid-name)
    (asserts! (is-none (map-get? domains { name: domain-name })) err-domain-taken)
    
    ;; Transfer registration fee
    (try! (stx-transfer? domain-registration-fee caller contract-owner))
    
    ;; Register domain
    (map-set domains
      { name: domain-name }
      {
        owner: caller,
        registered-at: stacks-block-height,
        expires-at: (+ stacks-block-height u52560), ;; ~1 year
        transfer-locked: false
      }
    )
    
    ;; Record history
    (map-set domain-history
      { domain: domain-name, version: u1 }
      {
        owner: caller,
        action: "registered",
        timestamp: stacks-block-height
      }
    )
    
    ;; Update stats
    (var-set total-domains-registered (+ (var-get total-domains-registered) u1))
    (var-set platform-fees-collected (+ (var-get platform-fees-collected) domain-registration-fee))
    
    (ok true)
  )
)

;; Update DNS record for a domain
(define-public (update-dns-record 
  (domain-name (string-ascii 64))
  (record-type (string-ascii 10))
  (record-value (string-ascii 256))
  (ttl uint)
)
  (let
    (
      (domain-info (unwrap! (map-get? domains { name: domain-name }) err-domain-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get owner domain-info) caller) err-not-domain-owner)
    
    ;; Set DNS record
    (map-set dns-records
      { domain: domain-name, record-type: record-type }
      {
        value: record-value,
        ttl: ttl,
        updated-at: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Create a subdomain
(define-public (create-subdomain 
  (parent-domain (string-ascii 64))
  (subdomain-name (string-ascii 64))
  (subdomain-owner principal)
)
  (let
    (
      (domain-info (unwrap! (map-get? domains { name: parent-domain }) err-domain-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get owner domain-info) caller) err-not-domain-owner)
    (asserts! (is-none (map-get? subdomains { parent-domain: parent-domain, subdomain: subdomain-name })) err-domain-taken)
    
    ;; Transfer subdomain fee
    (try! (stx-transfer? subdomain-fee caller contract-owner))
    
    ;; Create subdomain
    (map-set subdomains
      { parent-domain: parent-domain, subdomain: subdomain-name }
      {
        owner: subdomain-owner,
        created-at: stacks-block-height,
        delegated: true
      }
    )
    
    ;; Update stats
    (var-set total-subdomains-created (+ (var-get total-subdomains-created) u1))
    (var-set platform-fees-collected (+ (var-get platform-fees-collected) subdomain-fee))
    
    (ok true)
  )
)

;; Transfer domain ownership
(define-public (transfer-domain (domain-name (string-ascii 64)) (new-owner principal))
  (let
    (
      (domain-info (unwrap! (map-get? domains { name: domain-name }) err-domain-not-found))
      (caller tx-sender)
      (current-version (get-domain-version domain-name))
    )
    (asserts! (is-eq (get owner domain-info) caller) err-not-domain-owner)
    (asserts! (not (get transfer-locked domain-info)) err-transfer-failed)
    
    ;; Update domain owner
    (map-set domains
      { name: domain-name }
      (merge domain-info { owner: new-owner })
    )
    
    ;; Record transfer history
    (map-set domain-history
      { domain: domain-name, version: (+ current-version u1) }
      {
        owner: new-owner,
        action: "transferred",
        timestamp: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Renew domain registration
(define-public (renew-domain (domain-name (string-ascii 64)))
  (let
    (
      (domain-info (unwrap! (map-get? domains { name: domain-name }) err-domain-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get owner domain-info) caller) err-not-domain-owner)
    
    ;; Transfer renewal fee
    (try! (stx-transfer? domain-registration-fee caller contract-owner))
    
    ;; Extend expiration
    (map-set domains
      { name: domain-name }
      (merge domain-info { expires-at: (+ (get expires-at domain-info) u52560) })
    )
    
    (var-set platform-fees-collected (+ (var-get platform-fees-collected) domain-registration-fee))
    
    (ok true)
  )
)

;; Lock domain from transfers
(define-public (lock-domain-transfer (domain-name (string-ascii 64)))
  (let
    (
      (domain-info (unwrap! (map-get? domains { name: domain-name }) err-domain-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get owner domain-info) caller) err-not-domain-owner)
    
    (map-set domains
      { name: domain-name }
      (merge domain-info { transfer-locked: true })
    )
    
    (ok true)
  )
)

;; Unlock domain transfers
(define-public (unlock-domain-transfer (domain-name (string-ascii 64)))
  (let
    (
      (domain-info (unwrap! (map-get? domains { name: domain-name }) err-domain-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get owner domain-info) caller) err-not-domain-owner)
    
    (map-set domains
      { name: domain-name }
      (merge domain-info { transfer-locked: false })
    )
    
    (ok true)
  )
)

;; Revoke subdomain
(define-public (revoke-subdomain (parent-domain (string-ascii 64)) (subdomain-name (string-ascii 64)))
  (let
    (
      (domain-info (unwrap! (map-get? domains { name: parent-domain }) err-domain-not-found))
      (subdomain-info (unwrap! (map-get? subdomains { parent-domain: parent-domain, subdomain: subdomain-name }) err-subdomain-not-found))
      (caller tx-sender)
    )
    (asserts! (is-eq (get owner domain-info) caller) err-not-domain-owner)
    
    (map-delete subdomains { parent-domain: parent-domain, subdomain: subdomain-name })
    
    (ok true)
  )
)

;; read only functions

;; Resolve domain name to DNS records
(define-read-only (resolve-name (domain-name (string-ascii 64)) (record-type (string-ascii 10)))
  (ok (map-get? dns-records { domain: domain-name, record-type: record-type }))
)

;; Get domain information
(define-read-only (get-domain-info (domain-name (string-ascii 64)))
  (ok (map-get? domains { name: domain-name }))
)

;; Check if domain is available
(define-read-only (is-domain-available (domain-name (string-ascii 64)))
  (ok (is-none (map-get? domains { name: domain-name })))
)

;; Get subdomain info
(define-read-only (get-subdomain-info (parent-domain (string-ascii 64)) (subdomain-name (string-ascii 64)))
  (ok (map-get? subdomains { parent-domain: parent-domain, subdomain: subdomain-name }))
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-domains: (var-get total-domains-registered),
    total-subdomains: (var-get total-subdomains-created),
    fees-collected: (var-get platform-fees-collected)
  })
)

;; Check domain ownership
(define-read-only (is-domain-owner (domain-name (string-ascii 64)) (address principal))
  (match (map-get? domains { name: domain-name })
    domain-info (ok (is-eq (get owner domain-info) address))
    (ok false)
  )
)

;; Get domain history
(define-read-only (get-domain-history (domain-name (string-ascii 64)) (version uint))
  (ok (map-get? domain-history { domain: domain-name, version: version }))
)

;; private functions

;; Get current version number for domain history
(define-private (get-domain-version (domain-name (string-ascii 64)))
  u1
)
