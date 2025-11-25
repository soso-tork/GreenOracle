;; title: GreenOracle
;; version: 1.0.0
;; summary: Provides reliable price feeds and market data for carbon credit trading platforms
;; description: A decentralized oracle contract that manages carbon credit prices,
;; market data, and authorized data providers for green trading platforms

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-price (err u102))
(define-constant err-stale-data (err u103))
(define-constant err-oracle-not-found (err u104))
(define-constant err-already-authorized (err u105))
(define-constant err-invalid-timestamp (err u106))

;; Maximum age for price data (in blocks) - approximately 24 hours at ~10 min/block
(define-constant max-price-age u144)

;; data vars
;;
(define-data-var contract-paused bool false)

;; data maps
;;

;; Map of authorized oracle providers
(define-map authorized-oracles principal bool)

;; Map of carbon credit prices by type
;; Key: carbon-credit-type (string), Value: price data tuple
(define-map carbon-prices
    (string-ascii 50)
    {
        price: uint,              ;; Price in micro-USD (6 decimals)
        last-updated: uint,       ;; Block height when last updated
        oracle-address: principal ;; Address of oracle that provided the data
    }
)

;; Map of market data by metric type
(define-map market-data
    (string-ascii 50)
    {
        value: uint,              ;; Metric value
        last-updated: uint,       ;; Block height when last updated
        oracle-address: principal ;; Address of oracle that provided the data
    }
)

;; Map to track oracle update counts
(define-map oracle-update-count principal uint)

;; public functions
;;

;; Initialize contract - authorize the contract owner as first oracle
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set authorized-oracles contract-owner true))
    )
)

;; Add a new authorized oracle provider
(define-public (add-oracle (oracle-address principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? authorized-oracles oracle-address)) err-already-authorized)
        (ok (map-set authorized-oracles oracle-address true))
    )
)

;; Remove an authorized oracle provider
(define-public (remove-oracle (oracle-address principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete authorized-oracles oracle-address))
    )
)

;; Update carbon credit price
(define-public (update-carbon-price (credit-type (string-ascii 50)) (price uint))
    (begin
        (asserts! (not (var-get contract-paused)) err-not-authorized)
        (asserts! (is-oracle-authorized tx-sender) err-not-authorized)
        (asserts! (> price u0) err-invalid-price)

        ;; Update price data
        (map-set carbon-prices credit-type {
            price: price,
            last-updated: stacks-block-height,
            oracle-address: tx-sender
        })

        ;; Increment oracle update count
        (map-set oracle-update-count tx-sender
            (+ (default-to u0 (map-get? oracle-update-count tx-sender)) u1))

        (ok true)
    )
)

;; Update market data metric
(define-public (update-market-data (metric-type (string-ascii 50)) (value uint))
    (begin
        (asserts! (not (var-get contract-paused)) err-not-authorized)
        (asserts! (is-oracle-authorized tx-sender) err-not-authorized)

        ;; Update market data
        (map-set market-data metric-type {
            value: value,
            last-updated: stacks-block-height,
            oracle-address: tx-sender
        })

        ;; Increment oracle update count
        (map-set oracle-update-count tx-sender
            (+ (default-to u0 (map-get? oracle-update-count tx-sender)) u1))

        (ok true)
    )
)

;; Batch update multiple carbon prices
(define-public (batch-update-prices (updates (list 10 {credit-type: (string-ascii 50), price: uint})))
    (begin
        (asserts! (not (var-get contract-paused)) err-not-authorized)
        (asserts! (is-oracle-authorized tx-sender) err-not-authorized)
        (ok (map update-price-helper updates))
    )
)

;; Pause contract (emergency function)
(define-public (pause-contract)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set contract-paused true)
        (ok true)
    )
)

;; Unpause contract
(define-public (unpause-contract)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set contract-paused false)
        (ok true)
    )
)

;; read only functions
;;

;; Check if an address is an authorized oracle
(define-read-only (is-oracle-authorized (oracle-address principal))
    (default-to false (map-get? authorized-oracles oracle-address))
)

;; Get carbon credit price
(define-read-only (get-carbon-price (credit-type (string-ascii 50)))
    (map-get? carbon-prices credit-type)
)

;; Get carbon price with freshness check
(define-read-only (get-fresh-carbon-price (credit-type (string-ascii 50)))
    (let
        (
            (price-data (map-get? carbon-prices credit-type))
        )
        (match price-data
            data
                (if (is-price-fresh (get last-updated data))
                    (some data)
                    none
                )
            none
        )
    )
)

;; Get market data metric
(define-read-only (get-market-data (metric-type (string-ascii 50)))
    (map-get? market-data metric-type)
)

;; Get oracle update count
(define-read-only (get-oracle-update-count (oracle-address principal))
    (default-to u0 (map-get? oracle-update-count oracle-address))
)

;; Check if contract is paused
(define-read-only (is-contract-paused)
    (var-get contract-paused)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    contract-owner
)

;; Check if price data is fresh (within max-price-age blocks)
(define-read-only (is-price-fresh (last-updated uint))
    (<= (- stacks-block-height last-updated) max-price-age)
)

;; Get multiple carbon prices at once
(define-read-only (get-multiple-prices (credit-types (list 10 (string-ascii 50))))
    (map get-carbon-price credit-types)
)

;; private functions
;;

;; Helper function for batch updates
(define-private (update-price-helper (update {credit-type: (string-ascii 50), price: uint}))
    (begin
        (map-set carbon-prices (get credit-type update) {
            price: (get price update),
            last-updated: stacks-block-height,
            oracle-address: tx-sender
        })
        true
    )
)
