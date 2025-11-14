;; Prescription Medication Authenticity Tracker
;; A comprehensive system for tracking medication authenticity and supply chain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-expired (err u105))
(define-constant err-invalid-data (err u106))
(define-constant err-not-manufacturer (err u107))
(define-constant err-not-distributor (err u108))
(define-constant err-not-pharmacy (err u109))

;; Data Variables
(define-data-var medication-counter uint u0)
(define-data-var entity-counter uint u0)

;; Entity Types
(define-constant entity-type-manufacturer u1)
(define-constant entity-type-distributor u2)
(define-constant entity-type-pharmacy u3)
(define-constant entity-type-regulator u4)

;; Medication Status
(define-constant status-manufactured u1)
(define-constant status-in-transit u2)
(define-constant status-at-distributor u3)
(define-constant status-shipped-to-pharmacy u4)
(define-constant status-at-pharmacy u5)
(define-constant status-dispensed u6)
(define-constant status-recalled u7)

;; Data Maps
(define-map entities
  { entity-id: uint }
  {
    owner: principal,
    entity-type: uint,
    name: (string-ascii 50),
    license-number: (string-ascii 30),
    is-active: bool,
    registered-at: uint
  }
)

(define-map entity-principals
  { owner: principal }
  { entity-id: uint }
)

(define-map medications
  { medication-id: uint }
  {
    batch-number: (string-ascii 30),
    name: (string-ascii 50),
    manufacturer-id: uint,
    manufacture-date: uint,
    expiry-date: uint,
    quantity: uint,
    current-holder: uint,
    status: uint,
    is-recalled: bool
  }
)

(define-map medication-chain
  { medication-id: uint, sequence: uint }
  {
    from-entity: uint,
    to-entity: uint,
    timestamp: uint,
    status: uint,
    location: (string-ascii 50)
  }
)

(define-map chain-counter
  { medication-id: uint }
  { count: uint }
)

(define-map verifications
  { medication-id: uint, verifier: principal }
  {
    verified-at: uint,
    is-authentic: bool,
    notes: (string-ascii 100)
  }
)

;; Read-only functions
(define-read-only (get-entity (entity-id uint))
  (map-get? entities { entity-id: entity-id })
)

(define-read-only (get-entity-by-principal (owner principal))
  (match (map-get? entity-principals { owner: owner })
    entity-data (map-get? entities { entity-id: (get entity-id entity-data) })
    none
  )
)

(define-read-only (get-medication (medication-id uint))
  (map-get? medications { medication-id: medication-id })
)

(define-read-only (get-chain-entry (medication-id uint) (sequence uint))
  (map-get? medication-chain { medication-id: medication-id, sequence: sequence })
)

(define-read-only (get-chain-length (medication-id uint))
  (default-to { count: u0 } (map-get? chain-counter { medication-id: medication-id }))
)

(define-read-only (get-verification (medication-id uint) (verifier principal))
  (map-get? verifications { medication-id: medication-id, verifier: verifier })
)

(define-read-only (is-medication-authentic (medication-id uint))
  (match (map-get? medications { medication-id: medication-id })
    med (ok {
      exists: true,
      is-recalled: (get is-recalled med),
      is-expired: (> block-height (get expiry-date med)),
      status: (get status med)
    })
    (ok { exists: false, is-recalled: false, is-expired: false, status: u0 })
  )
)

(define-read-only (get-medication-counter)
  (ok (var-get medication-counter))
)

(define-read-only (get-entity-counter)
  (ok (var-get entity-counter))
)

;; Private functions
(define-private (is-entity-type (entity-id uint) (expected-type uint))
  (match (map-get? entities { entity-id: entity-id })
    entity (is-eq (get entity-type entity) expected-type)
    false
  )
)

(define-private (validate-string-input (input (string-ascii 50)))
  (and (> (len input) u0) (<= (len input) u50))
)

(define-private (validate-license (input (string-ascii 30)))
  (and (> (len input) u0) (<= (len input) u30))
)

(define-private (validate-location (input (string-ascii 50)))
  (and (> (len input) u0) (<= (len input) u50))
)

(define-private (validate-notes (input (string-ascii 100)))
  (<= (len input) u100)
)

(define-private (validate-batch (input (string-ascii 30)))
  (and (> (len input) u0) (<= (len input) u30))
)

;; Public functions - Entity Management
(define-public (register-entity (entity-type uint) (name (string-ascii 50)) (license-number (string-ascii 30)))
  (let
    (
      (new-id (+ (var-get entity-counter) u1))
      (existing (map-get? entity-principals { owner: tx-sender }))
      (validated-name name)
      (validated-license license-number)
    )
    (asserts! (is-none existing) err-already-exists)
    (asserts! (and (>= entity-type u1) (<= entity-type u4)) err-invalid-data)
    (asserts! (validate-string-input validated-name) err-invalid-data)
    (asserts! (validate-license validated-license) err-invalid-data)
    (map-set entities
      { entity-id: new-id }
      {
        owner: tx-sender,
        entity-type: entity-type,
        name: validated-name,
        license-number: validated-license,
        is-active: true,
        registered-at: block-height
      }
    )
    (map-set entity-principals { owner: tx-sender } { entity-id: new-id })
    (var-set entity-counter new-id)
    (ok new-id)
  )
)

(define-public (update-entity-status (entity-id uint) (is-active bool))
  (let
    (
      (validated-id entity-id)
      (entity (unwrap! (map-get? entities { entity-id: validated-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> validated-id u0) err-invalid-data)
    (map-set entities
      { entity-id: validated-id }
      (merge entity { is-active: is-active })
    )
    (ok true)
  )
)

;; Public functions - Medication Management
(define-public (manufacture-medication 
  (batch-number (string-ascii 30))
  (name (string-ascii 50))
  (manufacture-date uint)
  (expiry-date uint)
  (quantity uint))
  (let
    (
      (entity-data (unwrap! (map-get? entity-principals { owner: tx-sender }) err-unauthorized))
      (entity-id (get entity-id entity-data))
      (entity (unwrap! (map-get? entities { entity-id: entity-id }) err-not-found))
      (new-med-id (+ (var-get medication-counter) u1))
      (validated-batch batch-number)
      (validated-name name)
    )
    (asserts! (get is-active entity) err-unauthorized)
    (asserts! (is-eq (get entity-type entity) entity-type-manufacturer) err-not-manufacturer)
    (asserts! (< manufacture-date expiry-date) err-invalid-data)
    (asserts! (> quantity u0) err-invalid-data)
    (asserts! (validate-batch validated-batch) err-invalid-data)
    (asserts! (validate-string-input validated-name) err-invalid-data)
    (map-set medications
      { medication-id: new-med-id }
      {
        batch-number: validated-batch,
        name: validated-name,
        manufacturer-id: entity-id,
        manufacture-date: manufacture-date,
        expiry-date: expiry-date,
        quantity: quantity,
        current-holder: entity-id,
        status: status-manufactured,
        is-recalled: false
      }
    )
    (map-set medication-chain
      { medication-id: new-med-id, sequence: u0 }
      {
        from-entity: entity-id,
        to-entity: entity-id,
        timestamp: block-height,
        status: status-manufactured,
        location: (get name entity)
      }
    )
    (map-set chain-counter { medication-id: new-med-id } { count: u1 })
    (var-set medication-counter new-med-id)
    (ok new-med-id)
  )
)

(define-public (transfer-medication (medication-id uint) (to-entity-id uint) (location (string-ascii 50)))
  (let
    (
      (entity-data (unwrap! (map-get? entity-principals { owner: tx-sender }) err-unauthorized))
      (from-entity-id (get entity-id entity-data))
      (from-entity (unwrap! (map-get? entities { entity-id: from-entity-id }) err-not-found))
      (validated-to-id to-entity-id)
      (validated-med-id medication-id)
      (validated-location location)
      (to-entity (unwrap! (map-get? entities { entity-id: validated-to-id }) err-not-found))
      (med (unwrap! (map-get? medications { medication-id: validated-med-id }) err-not-found))
      (chain-data (get-chain-length validated-med-id))
      (new-sequence (get count chain-data))
      (new-status (if (is-eq (get entity-type to-entity) entity-type-distributor)
                    status-at-distributor
                    (if (is-eq (get entity-type to-entity) entity-type-pharmacy)
                      status-at-pharmacy
                      status-in-transit)))
    )
    (asserts! (> validated-med-id u0) err-invalid-data)
    (asserts! (> validated-to-id u0) err-invalid-data)
    (asserts! (validate-location validated-location) err-invalid-data)
    (asserts! (get is-active from-entity) err-unauthorized)
    (asserts! (get is-active to-entity) err-unauthorized)
    (asserts! (is-eq (get current-holder med) from-entity-id) err-unauthorized)
    (asserts! (not (get is-recalled med)) err-invalid-status)
    (asserts! (<= block-height (get expiry-date med)) err-expired)
    (map-set medications
      { medication-id: validated-med-id }
      (merge med { current-holder: validated-to-id, status: new-status })
    )
    (map-set medication-chain
      { medication-id: validated-med-id, sequence: new-sequence }
      {
        from-entity: from-entity-id,
        to-entity: validated-to-id,
        timestamp: block-height,
        status: new-status,
        location: validated-location
      }
    )
    (map-set chain-counter { medication-id: validated-med-id } { count: (+ new-sequence u1) })
    (ok true)
  )
)

(define-public (dispense-medication (medication-id uint))
  (let
    (
      (entity-data (unwrap! (map-get? entity-principals { owner: tx-sender }) err-unauthorized))
      (entity-id (get entity-id entity-data))
      (entity (unwrap! (map-get? entities { entity-id: entity-id }) err-not-found))
      (validated-med-id medication-id)
      (med (unwrap! (map-get? medications { medication-id: validated-med-id }) err-not-found))
    )
    (asserts! (> validated-med-id u0) err-invalid-data)
    (asserts! (get is-active entity) err-unauthorized)
    (asserts! (is-eq (get entity-type entity) entity-type-pharmacy) err-not-pharmacy)
    (asserts! (is-eq (get current-holder med) entity-id) err-unauthorized)
    (asserts! (not (get is-recalled med)) err-invalid-status)
    (asserts! (<= block-height (get expiry-date med)) err-expired)
    (map-set medications
      { medication-id: validated-med-id }
      (merge med { status: status-dispensed })
    )
    (ok true)
  )
)

(define-public (recall-medication (medication-id uint))
  (let
    (
      (validated-med-id medication-id)
      (med (unwrap! (map-get? medications { medication-id: validated-med-id }) err-not-found))
      (entity-data (unwrap! (map-get? entity-principals { owner: tx-sender }) err-unauthorized))
      (entity-id (get entity-id entity-data))
    )
    (asserts! (> validated-med-id u0) err-invalid-data)
    (asserts! (or 
      (is-eq tx-sender contract-owner)
      (is-eq entity-id (get manufacturer-id med))
    ) err-unauthorized)
    (map-set medications
      { medication-id: validated-med-id }
      (merge med { is-recalled: true, status: status-recalled })
    )
    (ok true)
  )
)

(define-public (verify-medication (medication-id uint) (is-authentic bool) (notes (string-ascii 100)))
  (let
    (
      (validated-med-id medication-id)
      (validated-auth is-authentic)
      (validated-notes notes)
      (med (unwrap! (map-get? medications { medication-id: validated-med-id }) err-not-found))
    )
    (asserts! (> validated-med-id u0) err-invalid-data)
    (asserts! (validate-notes validated-notes) err-invalid-data)
    (map-set verifications
      { medication-id: validated-med-id, verifier: tx-sender }
      {
        verified-at: block-height,
        is-authentic: validated-auth,
        notes: validated-notes
      }
    )
    (ok true)
  )
)