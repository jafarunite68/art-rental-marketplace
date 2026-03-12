;; Art Rental Marketplace
;; A decentralized platform for renting authenticated digital art pieces with NFT-backed ownership rights

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-params (err u104))
(define-constant err-not-available (err u105))
(define-constant err-insufficient-payment (err u106))
(define-constant err-rental-active (err u107))
(define-constant err-rental-expired (err u108))
(define-constant err-no-active-rental (err u109))
(define-constant err-insufficient-balance (err u110))
(define-constant err-invalid-duration (err u111))

;; Data Variables
(define-data-var artwork-counter uint u0)
(define-data-var rental-counter uint u0)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee
(define-data-var total-platform-revenue uint u0)

;; Data Maps
(define-map artworks
    { artwork-id: uint }
    {
        artist: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        artwork-uri: (string-ascii 256),
        daily-rate: uint,
        min-rental-days: uint,
        max-rental-days: uint,
        is-available: bool,
        total-rentals: uint,
        total-revenue: uint,
        created-at: uint
    }
)

(define-map rentals
    { rental-id: uint }
    {
        artwork-id: uint,
        renter: principal,
        artist: principal,
        rental-cost: uint,
        platform-fee: uint,
        start-block: uint,
        end-block: uint,
        duration-days: uint,
        is-active: bool,
        completed-at: (optional uint)
    }
)

(define-map active-rental-by-artwork
    { artwork-id: uint }
    { rental-id: uint }
)

(define-map artist-earnings
    { artist: principal }
    { total-earned: uint, total-artworks: uint, total-rentals: uint }
)

(define-map renter-history
    { renter: principal }
    { total-rentals: uint, total-spent: uint }
)

(define-map pending-withdrawals
    { artist: principal }
    { amount: uint }
)

;; Private Functions
(define-private (calculate-platform-fee (amount uint))
    (/ (* amount (var-get platform-fee-percentage)) u100)
)

(define-private (calculate-artist-payment (total-cost uint))
    (let
        (
            (platform-fee (calculate-platform-fee total-cost))
        )
        (- total-cost platform-fee)
    )
)

(define-private (update-artist-stats (artist principal) (amount uint))
    (let
        (
            (current-stats (default-to 
                { total-earned: u0, total-artworks: u0, total-rentals: u0 }
                (map-get? artist-earnings { artist: artist })
            ))
        )
        (map-set artist-earnings
            { artist: artist }
            {
                total-earned: (+ (get total-earned current-stats) amount),
                total-artworks: (get total-artworks current-stats),
                total-rentals: (+ (get total-rentals current-stats) u1)
            }
        )
    )
)

(define-private (update-renter-stats (renter principal) (amount uint))
    (let
        (
            (current-stats (default-to 
                { total-rentals: u0, total-spent: u0 }
                (map-get? renter-history { renter: renter })
            ))
        )
        (map-set renter-history
            { renter: renter }
            {
                total-rentals: (+ (get total-rentals current-stats) u1),
                total-spent: (+ (get total-spent current-stats) amount)
            }
        )
    )
)

;; Public Functions

;; Register new artwork for rental
(define-public (register-artwork 
    (title (string-ascii 100))
    (description (string-utf8 500))
    (artwork-uri (string-ascii 256))
    (daily-rate uint)
    (min-rental-days uint)
    (max-rental-days uint)
)
    (let
        (
            (artwork-id (+ (var-get artwork-counter) u1))
            (artist tx-sender)
        )
        (asserts! (> daily-rate u0) err-invalid-params)
        (asserts! (> min-rental-days u0) err-invalid-params)
        (asserts! (>= max-rental-days min-rental-days) err-invalid-params)
        (asserts! (<= max-rental-days u365) err-invalid-params)
        
        (map-set artworks
            { artwork-id: artwork-id }
            {
                artist: artist,
                title: title,
                description: description,
                artwork-uri: artwork-uri,
                daily-rate: daily-rate,
                min-rental-days: min-rental-days,
                max-rental-days: max-rental-days,
                is-available: true,
                total-rentals: u0,
                total-revenue: u0,
                created-at: burn-block-height
            }
        )
        
        (let
            (
                (current-stats (default-to 
                    { total-earned: u0, total-artworks: u0, total-rentals: u0 }
                    (map-get? artist-earnings { artist: artist })
                ))
            )
            (map-set artist-earnings
                { artist: artist }
                {
                    total-earned: (get total-earned current-stats),
                    total-artworks: (+ (get total-artworks current-stats) u1),
                    total-rentals: (get total-rentals current-stats)
                }
            )
        )
        
        (var-set artwork-counter artwork-id)
        (ok artwork-id)
    )
)

;; Initiate rental of artwork
(define-public (initiate-rental (artwork-id uint) (duration-days uint))
    (let
        (
            (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
            (rental-id (+ (var-get rental-counter) u1))
            (renter tx-sender)
            (rental-cost (* (get daily-rate artwork) duration-days))
            (platform-fee (calculate-platform-fee rental-cost))
            (artist-payment (calculate-artist-payment rental-cost))
        )
        (asserts! (get is-available artwork) err-not-available)
        (asserts! (>= duration-days (get min-rental-days artwork)) err-invalid-duration)
        (asserts! (<= duration-days (get max-rental-days artwork)) err-invalid-duration)
        (asserts! (is-none (map-get? active-rental-by-artwork { artwork-id: artwork-id })) err-rental-active)
        (asserts! (not (is-eq renter (get artist artwork))) err-unauthorized)
        
        (try! (stx-transfer? rental-cost renter (as-contract tx-sender)))
        
        (map-set rentals
            { rental-id: rental-id }
            {
                artwork-id: artwork-id,
                renter: renter,
                artist: (get artist artwork),
                rental-cost: rental-cost,
                platform-fee: platform-fee,
                start-block: burn-block-height,
                end-block: (+ burn-block-height (* duration-days u144)), ;; ~144 blocks per day
                duration-days: duration-days,
                is-active: true,
                completed-at: none
            }
        )
        
        (map-set active-rental-by-artwork
            { artwork-id: artwork-id }
            { rental-id: rental-id }
        )
        
        (map-set artworks
            { artwork-id: artwork-id }
            (merge artwork { total-rentals: (+ (get total-rentals artwork) u1) })
        )
        
        (update-renter-stats renter rental-cost)
        
        (var-set rental-counter rental-id)
        (ok rental-id)
    )
)

;; Complete rental and distribute payments
(define-public (complete-rental (rental-id uint))
    (let
        (
            (rental (unwrap! (map-get? rentals { rental-id: rental-id }) err-not-found))
            (artwork-id (get artwork-id rental))
            (artist (get artist rental))
            (artist-payment (calculate-artist-payment (get rental-cost rental)))
        )
        (asserts! (get is-active rental) err-no-active-rental)
        (asserts! (>= burn-block-height (get end-block rental)) err-rental-active)
        
        (try! (as-contract (stx-transfer? artist-payment tx-sender artist)))
        
        (var-set total-platform-revenue (+ (var-get total-platform-revenue) (get platform-fee rental)))
        
        (map-set rentals
            { rental-id: rental-id }
            (merge rental { 
                is-active: false,
                completed-at: (some burn-block-height)
            })
        )
        
        (map-delete active-rental-by-artwork { artwork-id: artwork-id })
        
        (let
            (
                (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
            )
            (map-set artworks
                { artwork-id: artwork-id }
                (merge artwork { 
                    total-revenue: (+ (get total-revenue artwork) artist-payment)
                })
            )
        )
        
        (update-artist-stats artist artist-payment)
        
        (ok true)
    )
)

;; Cancel active rental (only by renter or after expiration)
(define-public (cancel-rental (rental-id uint))
    (let
        (
            (rental (unwrap! (map-get? rentals { rental-id: rental-id }) err-not-found))
            (artwork-id (get artwork-id rental))
        )
        (asserts! (get is-active rental) err-no-active-rental)
        (asserts! (or 
            (is-eq tx-sender (get renter rental))
            (>= burn-block-height (get end-block rental))
        ) err-unauthorized)
        
        (map-set rentals
            { rental-id: rental-id }
            (merge rental { 
                is-active: false,
                completed-at: (some burn-block-height)
            })
        )
        
        (map-delete active-rental-by-artwork { artwork-id: artwork-id })
        
        (ok true)
    )
)

;; Update artwork rental price
(define-public (update-rental-price (artwork-id uint) (new-daily-rate uint))
    (let
        (
            (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get artist artwork)) err-unauthorized)
        (asserts! (> new-daily-rate u0) err-invalid-params)
        (asserts! (is-none (map-get? active-rental-by-artwork { artwork-id: artwork-id })) err-rental-active)
        
        (map-set artworks
            { artwork-id: artwork-id }
            (merge artwork { daily-rate: new-daily-rate })
        )
        
        (ok true)
    )
)

;; Toggle artwork availability
(define-public (toggle-availability (artwork-id uint))
    (let
        (
            (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get artist artwork)) err-unauthorized)
        (asserts! (is-none (map-get? active-rental-by-artwork { artwork-id: artwork-id })) err-rental-active)
        
        (map-set artworks
            { artwork-id: artwork-id }
            (merge artwork { is-available: (not (get is-available artwork)) })
        )
        
        (ok true)
    )
)

;; Update platform fee (contract owner only)
(define-public (update-platform-fee (new-fee-percentage uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee-percentage u20) err-invalid-params) ;; Max 20%
        (var-set platform-fee-percentage new-fee-percentage)
        (ok true)
    )
)

;; Read-Only Functions

;; Get artwork details
(define-read-only (get-artwork-details (artwork-id uint))
    (map-get? artworks { artwork-id: artwork-id })
)

;; Get rental details
(define-read-only (get-rental-details (rental-id uint))
    (map-get? rentals { rental-id: rental-id })
)

;; Get active rental for artwork
(define-read-only (get-active-rental (artwork-id uint))
    (map-get? active-rental-by-artwork { artwork-id: artwork-id })
)

;; Calculate rental cost
(define-read-only (calculate-rental-cost (artwork-id uint) (duration-days uint))
    (let
        (
            (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
        )
        (ok (* (get daily-rate artwork) duration-days))
    )
)

;; Check if artwork is available
(define-read-only (check-availability (artwork-id uint))
    (let
        (
            (artwork (unwrap! (map-get? artworks { artwork-id: artwork-id }) err-not-found))
        )
        (ok (and 
            (get is-available artwork)
            (is-none (map-get? active-rental-by-artwork { artwork-id: artwork-id }))
        ))
    )
)

;; Get artist earnings and statistics
(define-read-only (get-artist-stats (artist principal))
    (ok (default-to 
        { total-earned: u0, total-artworks: u0, total-rentals: u0 }
        (map-get? artist-earnings { artist: artist })
    ))
)

;; Get renter history
(define-read-only (get-renter-stats (renter principal))
    (ok (default-to 
        { total-rentals: u0, total-spent: u0 }
        (map-get? renter-history { renter: renter })
    ))
)

;; Get platform statistics
(define-read-only (get-platform-stats)
    (ok {
        total-artworks: (var-get artwork-counter),
        total-rentals: (var-get rental-counter),
        total-revenue: (var-get total-platform-revenue),
        current-fee-percentage: (var-get platform-fee-percentage)
    })
)

;; Get current counters
(define-read-only (get-counters)
    (ok {
        artwork-counter: (var-get artwork-counter),
        rental-counter: (var-get rental-counter)
    })
)

