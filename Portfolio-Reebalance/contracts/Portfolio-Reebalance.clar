;; Portfolio Rebalancer Contract
;; Allows synthetic portfolio rebalancing using options without spot trading

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-expired (err u104))
(define-constant err-invalid-amount (err u105))

;; Data Variables
(define-data-var next-position-id uint u0)

;; Data Maps
(define-map portfolios
    { manager: principal }
    {
        total-value: uint,
        last-rebalance: uint
    }
)

(define-map synthetic-positions
    { position-id: uint }
    {
        manager: principal,
        asset: (string-ascii 10),
        target-allocation: uint, ;; basis points (100 = 1%)
        current-allocation: uint,
        position-type: (string-ascii 10), ;; "call" or "put"
        strike-price: uint,
        expiry: uint,
        premium-paid: uint,
        active: bool
    }
)

(define-map position-index
    { manager: principal, index: uint }
    { position-id: uint }
)

(define-map manager-position-count
    { manager: principal }
    { count: uint }
)

;; Read-only functions
(define-read-only (get-portfolio (manager principal))
    (map-get? portfolios { manager: manager })
)

(define-read-only (get-position (position-id uint))
    (map-get? synthetic-positions { position-id: position-id })
)

(define-read-only (get-manager-position-count (manager principal))
    (default-to 
        { count: u0 }
        (map-get? manager-position-count { manager: manager })
    )
)

(define-read-only (get-position-by-index (manager principal) (index uint))
    (match (map-get? position-index { manager: manager, index: index })
        entry (map-get? synthetic-positions { position-id: (get position-id entry) })
        none
    )
)

;; Public functions
(define-public (initialize-portfolio (initial-value uint))
    (let
        (
            (existing-portfolio (map-get? portfolios { manager: tx-sender }))
        )
        (asserts! (is-none existing-portfolio) err-already-exists)
        (ok (map-set portfolios
            { manager: tx-sender }
            {
                total-value: initial-value,
                last-rebalance: stacks-block-height
            }
        ))
    )
)

(define-public (create-synthetic-position
    (asset (string-ascii 10))
    (target-allocation uint)
    (current-allocation uint)
    (position-type (string-ascii 10))
    (strike-price uint)
    (expiry uint)
    (premium-paid uint))
    (let
        (
            (position-id (var-get next-position-id))
            (portfolio (unwrap! (map-get? portfolios { manager: tx-sender }) err-not-found))
            (current-count (get count (get-manager-position-count tx-sender)))
        )
        (asserts! (> expiry stacks-block-height) err-expired)
        (asserts! (> premium-paid u0) err-invalid-amount)
        (asserts! (<= target-allocation u10000) err-invalid-amount) ;; max 100%
        
        ;; Create position
        (map-set synthetic-positions
            { position-id: position-id }
            {
                manager: tx-sender,
                asset: asset,
                target-allocation: target-allocation,
                current-allocation: current-allocation,
                position-type: position-type,
                strike-price: strike-price,
                expiry: expiry,
                premium-paid: premium-paid,
                active: true
            }
        )
        
        ;; Update index
        (map-set position-index
            { manager: tx-sender, index: current-count }
            { position-id: position-id }
        )
        
        ;; Update count
        (map-set manager-position-count
            { manager: tx-sender }
            { count: (+ current-count u1) }
        )
        
        ;; Update portfolio
        (map-set portfolios
            { manager: tx-sender }
            (merge portfolio { last-rebalance: stacks-block-height })
        )
        
        ;; Increment position ID
        (var-set next-position-id (+ position-id u1))
        
        (ok position-id)
    )
)

(define-public (close-position (position-id uint))
    (let
        (
            (position (unwrap! (map-get? synthetic-positions { position-id: position-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get manager position)) err-owner-only)
        (asserts! (get active position) err-not-found)
        
        (ok (map-set synthetic-positions
            { position-id: position-id }
            (merge position { active: false })
        ))
    )
)

(define-public (update-allocation (position-id uint) (new-allocation uint))
    (let
        (
            (position (unwrap! (map-get? synthetic-positions { position-id: position-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get manager position)) err-owner-only)
        (asserts! (get active position) err-not-found)
        (asserts! (<= new-allocation u10000) err-invalid-amount)
        
        (ok (map-set synthetic-positions
            { position-id: position-id }
            (merge position { current-allocation: new-allocation })
        ))
    )
)

(define-public (rebalance-portfolio (position-id uint) (adjustment uint))
    (let
        (
            (position (unwrap! (map-get? synthetic-positions { position-id: position-id }) err-not-found))
            (portfolio (unwrap! (map-get? portfolios { manager: tx-sender }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get manager position)) err-owner-only)
        (asserts! (get active position) err-not-found)
        (asserts! (< stacks-block-height (get expiry position)) err-expired)
        
        ;; Update position allocation
        (map-set synthetic-positions
            { position-id: position-id }
            (merge position { current-allocation: adjustment })
        )
        
        ;; Update portfolio timestamp
        (ok (map-set portfolios
            { manager: tx-sender }
            (merge portfolio { last-rebalance: stacks-block-height })
        ))
    )
)

;; Initialize contract
(begin
    (var-set next-position-id u0)
)