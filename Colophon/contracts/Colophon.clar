;; Colophon - Publisher's mark/signature on artwork
;; A subsidiary contract for managing digital signatures, watermarks, and publisher marks
;; on artworks within the ArtisanLab ecosystem

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u301))
(define-constant ERR_NOT_FOUND (err u302))
(define-constant ERR_ALREADY_EXISTS (err u303))
(define-constant ERR_INVALID_INPUT (err u304))
(define-constant ERR_INSUFFICIENT_PERMISSIONS (err u305))
(define-constant ERR_SIGNATURE_EXPIRED (err u306))
(define-constant ERR_INVALID_SIGNATURE (err u307))
(define-constant ERR_MAX_SIGNATURES_REACHED (err u308))
(define-constant ERR_SIGNATURE_LOCKED (err u309))
(define-constant ERR_INVALID_PUBLISHER (err u310))

;; Maximum limits
(define-constant MAX_SIGNATURES_PER_ARTWORK u10)
(define-constant MAX_SIGNATURE_DATA_SIZE u500)
(define-constant MAX_WATERMARK_SIZE u200)
(define-constant MAX_PUBLISHERS u100)

;; Data Variables
(define-data-var last-signature-id uint u0)
(define-data-var last-publisher-id uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5%
(define-data-var signature-registry-active bool true)

;; Data Maps

;; Digital signatures for artworks
(define-map artwork-signatures
  { artwork-id: uint, signature-id: uint }
  {
    signer: principal,
    signature-type: (string-ascii 30), ;; "creator", "publisher", "collaborator", "witness", "authenticator"
    signature-data: (string-ascii 500),
    signature-hash: (string-ascii 64),
    watermark-uri: (optional (string-ascii 256)),
    position-x: uint,
    position-y: uint,
    opacity: uint, ;; 0-100
    size: uint, ;; 0-100
    created-at: uint,
    expires-at: (optional uint),
    is-locked: bool,
    metadata: (string-ascii 200)
  }
)

;; Publisher registry
(define-map publishers
  uint
  {
    principal-id: principal,
    publisher-name: (string-ascii 100),
    publisher-mark: (string-ascii 200),
    watermark-template: (string-ascii 256),
    verification-level: (string-ascii 20), ;; "basic", "verified", "premium", "enterprise"
    registration-date: uint,
    last-active: uint,
    total-signatures: uint,
    reputation-score: uint,
    is-active: bool,
    contact-info: (string-ascii 300)
  }
)

;; Signature templates
(define-map signature-templates
  { creator: principal, template-name: (string-ascii 50) }
  {
    template-data: (string-ascii 500),
    watermark-uri: (string-ascii 256),
    default-position-x: uint,
    default-position-y: uint,
    default-opacity: uint,
    default-size: uint,
    created-at: uint,
    usage-count: uint,
    is-public: bool
  }
)

;; Signature verification records
(define-map signature-verifications
  { artwork-id: uint, signature-id: uint, verifier: principal }
  {
    verification-status: (string-ascii 20), ;; "pending", "verified", "disputed", "rejected"
    verification-date: uint,
    verification-notes: (string-ascii 200),
    verification-score: uint ;; 0-100
  }
)

;; Watermark configurations
(define-map watermark-configs
  { artwork-id: uint, config-name: (string-ascii 50) }
  {
    watermark-uri: (string-ascii 256),
    position-x: uint,
    position-y: uint,
    opacity: uint,
    size: uint,
    blend-mode: (string-ascii 20),
    is-removable: bool,
    created-by: principal,
    created-at: uint
  }
)

;; Publisher authentication keys
(define-map publisher-auth-keys
  { publisher-id: uint, key-name: (string-ascii 50) }
  {
    public-key: (string-ascii 128),
    key-type: (string-ascii 20), ;; "signing", "encryption", "verification"
    created-at: uint,
    expires-at: (optional uint),
    is-active: bool,
    usage-count: uint
  }
)

;; Signature audit trail
(define-map signature-audit
  { artwork-id: uint, signature-id: uint, audit-id: uint }
  {
    action: (string-ascii 50),
    actor: principal,
    timestamp: uint,
    details: (string-ascii 200),
    previous-state: (string-ascii 100),
    new-state: (string-ascii 100)
  }
)

;; Private Functions

(define-private (is-valid-signature-type (sig-type (string-ascii 30)))
  (or 
    (is-eq sig-type "creator")
    (is-eq sig-type "publisher") 
    (is-eq sig-type "collaborator")
    (is-eq sig-type "witness")
    (is-eq sig-type "authenticator")
  )
)

(define-private (is-authorized-signer (artwork-id uint) (signer principal))
  ;; In a real implementation, this would check against the main ArtisanLab contract
  ;; For now, we assume the signer is authorized if they can call the function
  true
)

(define-private (increment-publisher-signature-count (publisher-id uint))
  (match (map-get? publishers publisher-id)
    publisher (map-set publishers publisher-id 
      (merge publisher { 
        total-signatures: (+ (get total-signatures publisher) u1),
        last-active: stacks-block-height
      }))
    false
  )
)

(define-private (log-signature-audit (artwork-id uint) (signature-id uint) (action (string-ascii 50)) (details (string-ascii 200)))
  (let (
    (audit-id (+ (default-to u0 (get total-signatures (map-get? publishers u1))) u1))
  )
    (map-set signature-audit 
      { artwork-id: artwork-id, signature-id: signature-id, audit-id: audit-id }
      {
        action: action,
        actor: tx-sender,
        timestamp: stacks-block-height,
        details: details,
        previous-state: "",
        new-state: ""
      }
    )
  )
)

(define-private (validate-position-and-size (pos-x uint) (pos-y uint) (size uint) (opacity uint))
  (and 
    (<= pos-x u100)
    (<= pos-y u100)
    (<= size u100)
    (<= opacity u100)
    (> size u0)
    (> opacity u0)
  )
)

;; Read-only Functions

(define-read-only (get-artwork-signature (artwork-id uint) (signature-id uint))
  (map-get? artwork-signatures { artwork-id: artwork-id, signature-id: signature-id })
)

(define-read-only (get-publisher (publisher-id uint))
  (map-get? publishers publisher-id)
)

(define-read-only (get-signature-template (creator principal) (template-name (string-ascii 50)))
  (map-get? signature-templates { creator: creator, template-name: template-name })
)

(define-read-only (get-watermark-config (artwork-id uint) (config-name (string-ascii 50)))
  (map-get? watermark-configs { artwork-id: artwork-id, config-name: config-name })
)

(define-read-only (get-signature-verification (artwork-id uint) (signature-id uint) (verifier principal))
  (map-get? signature-verifications { artwork-id: artwork-id, signature-id: signature-id, verifier: verifier })
)

(define-read-only (get-publisher-auth-key (publisher-id uint) (key-name (string-ascii 50)))
  (map-get? publisher-auth-keys { publisher-id: publisher-id, key-name: key-name })
)

(define-read-only (get-last-signature-id)
  (var-get last-signature-id)
)

(define-read-only (get-last-publisher-id)
  (var-get last-publisher-id)
)

(define-read-only (get-platform-fee-percentage)
  (var-get platform-fee-percentage)
)

(define-read-only (is-signature-registry-active)
  (var-get signature-registry-active)
)

;; Public Functions

;; Publisher Registration
(define-public (register-publisher 
  (publisher-name (string-ascii 100))
  (publisher-mark (string-ascii 200))
  (watermark-template (string-ascii 256))
  (contact-info (string-ascii 300))
)
  (let (
    (publisher-id (+ (var-get last-publisher-id) u1))
  )
    (asserts! (var-get signature-registry-active) ERR_NOT_AUTHORIZED)
    (asserts! (> (len publisher-name) u0) ERR_INVALID_INPUT)
    (asserts! (> (len publisher-mark) u0) ERR_INVALID_INPUT)
    
    (map-set publishers publisher-id {
      principal-id: tx-sender,
      publisher-name: publisher-name,
      publisher-mark: publisher-mark,
      watermark-template: watermark-template,
      verification-level: "basic",
      registration-date: stacks-block-height,
      last-active: stacks-block-height,
      total-signatures: u0,
      reputation-score: u50, ;; Start with neutral score
      is-active: true,
      contact-info: contact-info
    })
    
    (var-set last-publisher-id publisher-id)
    (ok publisher-id)
  )
)

(define-public (update-publisher-info
  (publisher-id uint)
  (publisher-name (string-ascii 100))
  (publisher-mark (string-ascii 200))
  (contact-info (string-ascii 300))
)
  (let (
    (publisher (unwrap! (map-get? publishers publisher-id) ERR_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get principal-id publisher)) ERR_NOT_AUTHORIZED)
    (asserts! (get is-active publisher) ERR_INVALID_PUBLISHER)
    
    (map-set publishers publisher-id (merge publisher {
      publisher-name: publisher-name,
      publisher-mark: publisher-mark,
      contact-info: contact-info,
      last-active: stacks-block-height
    }))
    
    (ok true)
  )
)

;; Signature Management
(define-public (create-artwork-signature
  (artwork-id uint)
  (signature-type (string-ascii 30))
  (signature-data (string-ascii 500))
  (signature-hash (string-ascii 64))
  (watermark-uri (optional (string-ascii 256)))
  (position-x uint)
  (position-y uint)
  (opacity uint)
  (size uint)
  (expires-at (optional uint))
  (metadata (string-ascii 200))
)
  (let (
    (signature-id (+ (var-get last-signature-id) u1))
  )
    (asserts! (var-get signature-registry-active) ERR_NOT_AUTHORIZED)
    (asserts! (is-authorized-signer artwork-id tx-sender) ERR_INSUFFICIENT_PERMISSIONS)
    (asserts! (is-valid-signature-type signature-type) ERR_INVALID_INPUT)
    (asserts! (> (len signature-data) u0) ERR_INVALID_INPUT)
    (asserts! (> (len signature-hash) u0) ERR_INVALID_INPUT)
    (asserts! (validate-position-and-size position-x position-y size opacity) ERR_INVALID_INPUT)
    
    ;; Validate expiration date if provided
    (match expires-at
      exp-time (asserts! (> exp-time stacks-block-height) ERR_SIGNATURE_EXPIRED)
      true
    )
    
    (map-set artwork-signatures { artwork-id: artwork-id, signature-id: signature-id } {
      signer: tx-sender,
      signature-type: signature-type,
      signature-data: signature-data,
      signature-hash: signature-hash,
      watermark-uri: watermark-uri,
      position-x: position-x,
      position-y: position-y,
      opacity: opacity,
      size: size,
      created-at: stacks-block-height,
      expires-at: expires-at,
      is-locked: false,
      metadata: metadata
    })
    
    ;; Log audit trail
    (log-signature-audit artwork-id signature-id "created" "Signature created")
    
    ;; Update last signature ID
    (var-set last-signature-id signature-id)
    
    (ok signature-id)
  )
)

(define-public (update-signature-watermark
  (artwork-id uint)
  (signature-id uint)
  (position-x uint)
  (position-y uint)
  (opacity uint)
  (size uint)
)
  (let (
    (signature (unwrap! (map-get? artwork-signatures { artwork-id: artwork-id, signature-id: signature-id }) ERR_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get signer signature)) ERR_NOT_AUTHORIZED)
    (asserts! (not (get is-locked signature)) ERR_SIGNATURE_LOCKED)
    (asserts! (validate-position-and-size position-x position-y size opacity) ERR_INVALID_INPUT)
    
    ;; Check if signature is not expired
    (match (get expires-at signature)
      exp-time (asserts! (> exp-time stacks-block-height) ERR_SIGNATURE_EXPIRED)
      true
    )
    
    (map-set artwork-signatures { artwork-id: artwork-id, signature-id: signature-id }
      (merge signature {
        position-x: position-x,
        position-y: position-y,
        opacity: opacity,
        size: size
      })
    )
    
    (log-signature-audit artwork-id signature-id "watermark_updated" "Watermark position/size updated")
    (ok true)
  )
)

(define-public (lock-signature (artwork-id uint) (signature-id uint))
  (let (
    (signature (unwrap! (map-get? artwork-signatures { artwork-id: artwork-id, signature-id: signature-id }) ERR_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get signer signature)) ERR_NOT_AUTHORIZED)
    
    (map-set artwork-signatures { artwork-id: artwork-id, signature-id: signature-id }
      (merge signature { is-locked: true })
    )
    
    (log-signature-audit artwork-id signature-id "locked" "Signature locked")
    (ok true)
  )
)

;; Template Management
(define-public (create-signature-template
  (template-name (string-ascii 50))
  (template-data (string-ascii 500))
  (watermark-uri (string-ascii 256))
  (default-position-x uint)
  (default-position-y uint)
  (default-opacity uint)
  (default-size uint)
  (is-public bool)
)
  (let (
    (existing-template (map-get? signature-templates { creator: tx-sender, template-name: template-name }))
  )
    (asserts! (is-none existing-template) ERR_ALREADY_EXISTS)
    (asserts! (> (len template-name) u0) ERR_INVALID_INPUT)
    (asserts! (> (len template-data) u0) ERR_INVALID_INPUT)
    (asserts! (validate-position-and-size default-position-x default-position-y default-size default-opacity) ERR_INVALID_INPUT)
    
    (map-set signature-templates { creator: tx-sender, template-name: template-name } {
      template-data: template-data,
      watermark-uri: watermark-uri,
      default-position-x: default-position-x,
      default-position-y: default-position-y,
      default-opacity: default-opacity,
      default-size: default-size,
      created-at: stacks-block-height,
      usage-count: u0,
      is-public: is-public
    })
    
    (ok true)
  )
)

;; Watermark Configuration
(define-public (create-watermark-config
  (artwork-id uint)
  (config-name (string-ascii 50))
  (watermark-uri (string-ascii 256))
  (position-x uint)
  (position-y uint)
  (opacity uint)
  (size uint)
  (blend-mode (string-ascii 20))
  (is-removable bool)
)
  (let (
    (existing-config (map-get? watermark-configs { artwork-id: artwork-id, config-name: config-name }))
  )
    (asserts! (is-none existing-config) ERR_ALREADY_EXISTS)
    (asserts! (is-authorized-signer artwork-id tx-sender) ERR_INSUFFICIENT_PERMISSIONS)
    (asserts! (> (len config-name) u0) ERR_INVALID_INPUT)
    (asserts! (> (len watermark-uri) u0) ERR_INVALID_INPUT)
    (asserts! (validate-position-and-size position-x position-y size opacity) ERR_INVALID_INPUT)
    
    (map-set watermark-configs { artwork-id: artwork-id, config-name: config-name } {
      watermark-uri: watermark-uri,
      position-x: position-x,
      position-y: position-y,
      opacity: opacity,
      size: size,
      blend-mode: blend-mode,
      is-removable: is-removable,
      created-by: tx-sender,
      created-at: stacks-block-height
    })
    
    (ok true)
  )
)

;; Verification System
(define-public (verify-signature
  (artwork-id uint)
  (signature-id uint)
  (verification-status (string-ascii 20))
  (verification-notes (string-ascii 200))
  (verification-score uint)
)
  (let (
    (signature (unwrap! (map-get? artwork-signatures { artwork-id: artwork-id, signature-id: signature-id }) ERR_NOT_FOUND))
  )
    (asserts! (or (is-eq verification-status "verified") 
                  (is-eq verification-status "disputed") 
                  (is-eq verification-status "rejected")) ERR_INVALID_INPUT)
    (asserts! (<= verification-score u100) ERR_INVALID_INPUT)
    
    (map-set signature-verifications { artwork-id: artwork-id, signature-id: signature-id, verifier: tx-sender } {
      verification-status: verification-status,
      verification-date: stacks-block-height,
      verification-notes: verification-notes,
      verification-score: verification-score
    })
    
    (log-signature-audit artwork-id signature-id "verified" verification-notes)
    (ok true)
  )
)

;; Publisher Authentication
(define-public (add-publisher-auth-key
  (publisher-id uint)
  (key-name (string-ascii 50))
  (public-key (string-ascii 128))
  (key-type (string-ascii 20))
  (expires-at (optional uint))
)
  (let (
    (publisher (unwrap! (map-get? publishers publisher-id) ERR_NOT_FOUND))
    (existing-key (map-get? publisher-auth-keys { publisher-id: publisher-id, key-name: key-name }))
  )
    (asserts! (is-eq tx-sender (get principal-id publisher)) ERR_NOT_AUTHORIZED)
    (asserts! (is-none existing-key) ERR_ALREADY_EXISTS)
    (asserts! (or (is-eq key-type "signing") 
                  (is-eq key-type "encryption") 
                  (is-eq key-type "verification")) ERR_INVALID_INPUT)
    (asserts! (> (len public-key) u0) ERR_INVALID_INPUT)
    
    (map-set publisher-auth-keys { publisher-id: publisher-id, key-name: key-name } {
      public-key: public-key,
      key-type: key-type,
      created-at: stacks-block-height,
      expires-at: expires-at,
      is-active: true,
      usage-count: u0
    })
    
    (ok true)
  )
)

;; Admin Functions
(define-public (set-platform-fee-percentage (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (<= new-fee u1000) ERR_INVALID_INPUT) ;; Max 10%
    (ok (var-set platform-fee-percentage new-fee))
  )
)

(define-public (toggle-signature-registry (active bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (ok (var-set signature-registry-active active))
  )
)

(define-public (update-publisher-verification-level (publisher-id uint) (verification-level (string-ascii 20)))
  (let (
    (publisher (unwrap! (map-get? publishers publisher-id) ERR_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (or (is-eq verification-level "basic")
                  (is-eq verification-level "verified") 
                  (is-eq verification-level "premium")
                  (is-eq verification-level "enterprise")) ERR_INVALID_INPUT)
    
    (map-set publishers publisher-id (merge publisher { 
      verification-level: verification-level,
      last-active: stacks-block-height
    }))
    
    (ok true)
  )
)