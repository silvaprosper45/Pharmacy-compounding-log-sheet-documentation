;; Compounding Log Manager Smart Contract
;; Manages pharmaceutical compounding documentation and quality assurance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-batch-finalized (err u105))
(define-constant err-batch-not-finalized (err u106))
(define-constant err-not-pharmacist (err u107))
(define-constant err-ingredient-expired (err u108))
(define-constant err-invalid-status (err u109))

;; Data Variables
(define-data-var compound-id-nonce uint u0)
(define-data-var ingredient-id-nonce uint u0)
(define-data-var batch-id-nonce uint u0)
(define-data-var calculation-id-nonce uint u0)
(define-data-var total-compounds uint u0)
(define-data-var total-batches uint u0)
(define-data-var total-ingredients uint u0)

;; Data Maps

;; Compound Formulations
(define-map compounds
    { compound-id: uint }
    {
        name: (string-ascii 200),
        category: (string-ascii 50),
        preparation-method: (string-ascii 200),
        storage-requirements: (string-ascii 200),
        bud-guidelines: (string-ascii 100),
        registered-at: uint,
        active: bool
    }
)

;; Ingredients
(define-map ingredients
    { ingredient-id: uint }
    {
        name: (string-ascii 200),
        cas-number: (string-ascii 50),
        supplier: (string-ascii 100),
        storage-conditions: (string-ascii 200),
        hazard-class: (string-ascii 50),
        registered-at: uint,
        active: bool
    }
)

;; Ingredient Lots
(define-map ingredient-lots
    { ingredient-id: uint, lot-number: (string-ascii 50) }
    {
        expiration-date: uint,
        quantity-received: (string-ascii 50),
        received-date: uint,
        supplier-reference: (string-ascii 100)
    }
)

;; Batch Records
(define-map batch-records
    { batch-id: uint }
    {
        compound-id: uint,
        preparation-date: uint,
        expiration-date: uint,
        pharmacist: principal,
        technician: principal,
        quantity-prepared: (string-ascii 50),
        batch-number: (string-ascii 50),
        status: (string-ascii 20),
        finalized: bool,
        approved: bool,
        approved-at: uint
    }
)

;; Batch Ingredients (linking ingredients to batches)
(define-map batch-ingredients
    { batch-id: uint, ingredient-id: uint }
    {
        lot-number: (string-ascii 50),
        quantity-used: (string-ascii 50),
        recorded-at: uint
    }
)

;; Calculations
(define-map calculations
    { calculation-id: uint }
    {
        batch-id: uint,
        calculation-type: (string-ascii 100),
        formula: (string-ascii 200),
        input-values: (string-ascii 200),
        result: (string-ascii 100),
        verified: bool,
        recorded-at: uint
    }
)

;; Quality Control Checks
(define-map quality-checks
    { batch-id: uint, check-number: uint }
    {
        check-type: (string-ascii 100),
        result: (string-ascii 100),
        performed-by: principal,
        performed-at: uint,
        passed: bool
    }
)

;; Authorized Personnel (pharmacists and technicians)
(define-map authorized-personnel
    { user: principal }
    {
        role: (string-ascii 50),
        license-number: (string-ascii 50),
        authorized: bool,
        authorized-at: uint
    }
)

;; Deviations
(define-map deviations
    { batch-id: uint, deviation-number: uint }
    {
        description: (string-ascii 300),
        corrective-action: (string-ascii 300),
        documented-by: principal,
        documented-at: uint
    }
)

;; Batch History Tracking
(define-map compound-batch-history
    { compound-id: uint }
    { batch-ids: (list 100 uint) }
)

;; Ingredient Usage Tracking
(define-map ingredient-usage-history
    { ingredient-id: uint }
    { batch-ids: (list 200 uint) }
)

;; Read-Only Functions

;; Get compound information
(define-read-only (get-compound (compound-id uint))
    (map-get? compounds { compound-id: compound-id })
)

;; Get ingredient information
(define-read-only (get-ingredient (ingredient-id uint))
    (map-get? ingredients { ingredient-id: ingredient-id })
)

;; Get ingredient lot information
(define-read-only (get-ingredient-lot (ingredient-id uint) (lot-number (string-ascii 50)))
    (map-get? ingredient-lots { ingredient-id: ingredient-id, lot-number: lot-number })
)

;; Get batch record
(define-read-only (get-batch-record (batch-id uint))
    (map-get? batch-records { batch-id: batch-id })
)

;; Get batch ingredients
(define-read-only (get-batch-ingredient (batch-id uint) (ingredient-id uint))
    (map-get? batch-ingredients { batch-id: batch-id, ingredient-id: ingredient-id })
)

;; Get calculation
(define-read-only (get-calculation (calculation-id uint))
    (map-get? calculations { calculation-id: calculation-id })
)

;; Get quality check
(define-read-only (get-quality-check (batch-id uint) (check-number uint))
    (map-get? quality-checks { batch-id: batch-id, check-number: check-number })
)

;; Get deviation
(define-read-only (get-deviation (batch-id uint) (deviation-number uint))
    (map-get? deviations { batch-id: batch-id, deviation-number: deviation-number })
)

;; Get personnel information
(define-read-only (get-personnel (user principal))
    (map-get? authorized-personnel { user: user })
)

;; Check if user is pharmacist
(define-read-only (is-pharmacist (user principal))
    (match (map-get? authorized-personnel { user: user })
        record 
            (and 
                (get authorized record)
                (is-eq (get role record) "pharmacist")
            )
        false
    )
)

;; Check if user is authorized
(define-read-only (is-authorized (user principal))
    (match (map-get? authorized-personnel { user: user })
        record (get authorized record)
        false
    )
)

;; Get compound batch history
(define-read-only (get-compound-batches (compound-id uint))
    (map-get? compound-batch-history { compound-id: compound-id })
)

;; Get ingredient usage history
(define-read-only (get-ingredient-history (ingredient-id uint))
    (map-get? ingredient-usage-history { ingredient-id: ingredient-id })
)

;; Get system statistics
(define-read-only (get-system-stats)
    {
        total-compounds: (var-get total-compounds),
        total-batches: (var-get total-batches),
        total-ingredients: (var-get total-ingredients)
    }
)

;; Public Functions

;; Register a new compound
(define-public (register-compound
    (name (string-ascii 200))
    (category (string-ascii 50))
    (preparation-method (string-ascii 200))
    (storage-requirements (string-ascii 200))
    (bud-guidelines (string-ascii 100)))
    (let
        (
            (new-compound-id (+ (var-get compound-id-nonce) u1))
        )
        (asserts! (is-authorized tx-sender) err-unauthorized)
        
        (map-set compounds
            { compound-id: new-compound-id }
            {
                name: name,
                category: category,
                preparation-method: preparation-method,
                storage-requirements: storage-requirements,
                bud-guidelines: bud-guidelines,
                registered-at: block-height,
                active: true
            }
        )
        
        ;; Initialize batch history
        (map-set compound-batch-history
            { compound-id: new-compound-id }
            { batch-ids: (list) }
        )
        
        (var-set compound-id-nonce new-compound-id)
        (var-set total-compounds (+ (var-get total-compounds) u1))
        
        (ok new-compound-id)
    )
)

;; Register a new ingredient
(define-public (register-ingredient
    (name (string-ascii 200))
    (cas-number (string-ascii 50))
    (supplier (string-ascii 100))
    (storage-conditions (string-ascii 200))
    (hazard-class (string-ascii 50)))
    (let
        (
            (new-ingredient-id (+ (var-get ingredient-id-nonce) u1))
        )
        (asserts! (is-authorized tx-sender) err-unauthorized)
        
        (map-set ingredients
            { ingredient-id: new-ingredient-id }
            {
                name: name,
                cas-number: cas-number,
                supplier: supplier,
                storage-conditions: storage-conditions,
                hazard-class: hazard-class,
                registered-at: block-height,
                active: true
            }
        )
        
        ;; Initialize usage history
        (map-set ingredient-usage-history
            { ingredient-id: new-ingredient-id }
            { batch-ids: (list) }
        )
        
        (var-set ingredient-id-nonce new-ingredient-id)
        (var-set total-ingredients (+ (var-get total-ingredients) u1))
        
        (ok new-ingredient-id)
    )
)

;; Record ingredient lot
(define-public (record-ingredient-lot
    (ingredient-id uint)
    (lot-number (string-ascii 50))
    (expiration-date uint)
    (quantity-received (string-ascii 50))
    (supplier-reference (string-ascii 100)))
    (begin
        (asserts! (is-authorized tx-sender) err-unauthorized)
        (asserts! (is-some (map-get? ingredients { ingredient-id: ingredient-id })) err-not-found)
        
        (map-set ingredient-lots
            { ingredient-id: ingredient-id, lot-number: lot-number }
            {
                expiration-date: expiration-date,
                quantity-received: quantity-received,
                received-date: block-height,
                supplier-reference: supplier-reference
            }
        )
        
        (ok true)
    )
)

;; Create batch record
(define-public (create-batch-record
    (compound-id uint)
    (expiration-date uint)
    (technician principal)
    (quantity-prepared (string-ascii 50))
    (batch-number (string-ascii 50)))
    (let
        (
            (new-batch-id (+ (var-get batch-id-nonce) u1))
        )
        (asserts! (is-pharmacist tx-sender) err-not-pharmacist)
        (asserts! (is-some (map-get? compounds { compound-id: compound-id })) err-not-found)
        
        (map-set batch-records
            { batch-id: new-batch-id }
            {
                compound-id: compound-id,
                preparation-date: block-height,
                expiration-date: expiration-date,
                pharmacist: tx-sender,
                technician: technician,
                quantity-prepared: quantity-prepared,
                batch-number: batch-number,
                status: "in-progress",
                finalized: false,
                approved: false,
                approved-at: u0
            }
        )
        
        ;; Update compound batch history
        (match (map-get? compound-batch-history { compound-id: compound-id })
            history
                (map-set compound-batch-history
                    { compound-id: compound-id }
                    { batch-ids: (unwrap-panic (as-max-len? (append (get batch-ids history) new-batch-id) u100)) }
                )
            (map-set compound-batch-history
                { compound-id: compound-id }
                { batch-ids: (list new-batch-id) }
            )
        )
        
        (var-set batch-id-nonce new-batch-id)
        (var-set total-batches (+ (var-get total-batches) u1))
        
        (ok new-batch-id)
    )
)

;; Link ingredient to batch
(define-public (link-ingredient-to-batch
    (batch-id uint)
    (ingredient-id uint)
    (lot-number (string-ascii 50))
    (quantity-used (string-ascii 50)))
    (begin
        (asserts! (is-authorized tx-sender) err-unauthorized)
        
        ;; Verify batch exists and not finalized
        (match (map-get? batch-records { batch-id: batch-id })
            batch (asserts! (not (get finalized batch)) err-batch-finalized)
            (asserts! false err-not-found)
        )
        
        ;; Verify ingredient and lot exist
        (asserts! (is-some (map-get? ingredients { ingredient-id: ingredient-id })) err-not-found)
        (asserts! (is-some (map-get? ingredient-lots { ingredient-id: ingredient-id, lot-number: lot-number })) err-not-found)
        
        (map-set batch-ingredients
            { batch-id: batch-id, ingredient-id: ingredient-id }
            {
                lot-number: lot-number,
                quantity-used: quantity-used,
                recorded-at: block-height
            }
        )
        
        ;; Update ingredient usage history
        (match (map-get? ingredient-usage-history { ingredient-id: ingredient-id })
            history
                (map-set ingredient-usage-history
                    { ingredient-id: ingredient-id }
                    { batch-ids: (unwrap-panic (as-max-len? (append (get batch-ids history) batch-id) u200)) }
                )
            (map-set ingredient-usage-history
                { ingredient-id: ingredient-id }
                { batch-ids: (list batch-id) }
            )
        )
        
        (ok true)
    )
)

;; Record calculation
(define-public (record-calculation
    (batch-id uint)
    (calculation-type (string-ascii 100))
    (formula (string-ascii 200))
    (input-values (string-ascii 200))
    (result (string-ascii 100)))
    (let
        (
            (new-calculation-id (+ (var-get calculation-id-nonce) u1))
        )
        (asserts! (is-authorized tx-sender) err-unauthorized)
        (asserts! (is-some (map-get? batch-records { batch-id: batch-id })) err-not-found)
        
        (map-set calculations
            { calculation-id: new-calculation-id }
            {
                batch-id: batch-id,
                calculation-type: calculation-type,
                formula: formula,
                input-values: input-values,
                result: result,
                verified: false,
                recorded-at: block-height
            }
        )
        
        (var-set calculation-id-nonce new-calculation-id)
        
        (ok new-calculation-id)
    )
)

;; Verify calculation
(define-public (verify-calculation (calculation-id uint))
    (begin
        (asserts! (is-pharmacist tx-sender) err-not-pharmacist)
        
        (match (map-get? calculations { calculation-id: calculation-id })
            calc
                (begin
                    (map-set calculations
                        { calculation-id: calculation-id }
                        (merge calc { verified: true })
                    )
                    (ok true)
                )
            err-not-found
        )
    )
)

;; Record quality check
(define-public (record-quality-check
    (batch-id uint)
    (check-number uint)
    (check-type (string-ascii 100))
    (result (string-ascii 100))
    (passed bool))
    (begin
        (asserts! (is-authorized tx-sender) err-unauthorized)
        (asserts! (is-some (map-get? batch-records { batch-id: batch-id })) err-not-found)
        
        (map-set quality-checks
            { batch-id: batch-id, check-number: check-number }
            {
                check-type: check-type,
                result: result,
                performed-by: tx-sender,
                performed-at: block-height,
                passed: passed
            }
        )
        
        (ok true)
    )
)

;; Document deviation
(define-public (document-deviation
    (batch-id uint)
    (deviation-number uint)
    (description (string-ascii 300))
    (corrective-action (string-ascii 300)))
    (begin
        (asserts! (is-authorized tx-sender) err-unauthorized)
        (asserts! (is-some (map-get? batch-records { batch-id: batch-id })) err-not-found)
        
        (map-set deviations
            { batch-id: batch-id, deviation-number: deviation-number }
            {
                description: description,
                corrective-action: corrective-action,
                documented-by: tx-sender,
                documented-at: block-height
            }
        )
        
        (ok true)
    )
)

;; Finalize batch
(define-public (finalize-batch (batch-id uint))
    (begin
        (asserts! (is-pharmacist tx-sender) err-not-pharmacist)
        
        (match (map-get? batch-records { batch-id: batch-id })
            batch
                (begin
                    (asserts! (not (get finalized batch)) err-batch-finalized)
                    (map-set batch-records
                        { batch-id: batch-id }
                        (merge batch { status: "finalized", finalized: true })
                    )
                    (ok true)
                )
            err-not-found
        )
    )
)

;; Approve batch
(define-public (approve-batch (batch-id uint))
    (begin
        (asserts! (is-pharmacist tx-sender) err-not-pharmacist)
        
        (match (map-get? batch-records { batch-id: batch-id })
            batch
                (begin
                    (asserts! (get finalized batch) err-batch-not-finalized)
                    (map-set batch-records
                        { batch-id: batch-id }
                        (merge batch { approved: true, approved-at: block-height, status: "approved" })
                    )
                    (ok true)
                )
            err-not-found
        )
    )
)

;; Authorize personnel
(define-public (authorize-personnel
    (user principal)
    (role (string-ascii 50))
    (license-number (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set authorized-personnel
            { user: user }
            {
                role: role,
                license-number: license-number,
                authorized: true,
                authorized-at: block-height
            }
        )
        
        (ok true)
    )
)

;; Revoke authorization
(define-public (revoke-authorization (user principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (match (map-get? authorized-personnel { user: user })
            personnel
                (begin
                    (map-set authorized-personnel
                        { user: user }
                        (merge personnel { authorized: false })
                    )
                    (ok true)
                )
            err-not-found
        )
    )
)

;; Update compound status
(define-public (update-compound-status (compound-id uint) (active bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (match (map-get? compounds { compound-id: compound-id })
            compound
                (begin
                    (map-set compounds
                        { compound-id: compound-id }
                        (merge compound { active: active })
                    )
                    (ok true)
                )
            err-not-found
        )
    )
)

