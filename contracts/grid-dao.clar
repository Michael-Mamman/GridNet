;; GridNet Smart Grid DAO Contract
;; Decentralized energy grid management with automated balancing and governance

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u401))
(define-constant ERR-INVALID-AMOUNT (err u402))
(define-constant ERR-INSUFFICIENT-BALANCE (err u403))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u404))
(define-constant ERR-VOTING-ENDED (err u405))
(define-constant ERR-ALREADY-VOTED (err u406))
(define-constant ERR-PROPOSAL-ACTIVE (err u407))
(define-constant ERR-GRID-EMERGENCY (err u408))
(define-constant ERR-PRODUCER-EXISTS (err u409))
(define-constant ERR-CONSUMER-EXISTS (err u410))
(define-constant MIN-VOTING-PERIOD u144) ;; 24 hours in blocks
(define-constant MAX-VOTING-PERIOD u1008) ;; 1 week in blocks
(define-constant BASE-ENERGY-PRICE u100) ;; Base price per kWh in microSTX
(define-constant GRID-STABILITY-THRESHOLD u90) ;; 90% balance threshold

;; Data Variables
(define-data-var total-energy-produced uint u0)
(define-data-var total-energy-consumed uint u0)
(define-data-var current-energy-price uint BASE-ENERGY-PRICE)
(define-data-var grid-emergency-status bool false)
(define-data-var proposal-counter uint u0)
(define-data-var dao-treasury uint u0)
(define-data-var grid-operators (list 10 principal) (list))

;; Data Maps
(define-map energy-producers principal 
    {
        capacity: uint,
        current-production: uint,
        total-produced: uint,
        reputation-score: uint,
        is-active: bool,
        registration-block: uint
    }
)

(define-map energy-consumers principal 
    {
        demand: uint,
        current-consumption: uint,
        total-consumed: uint,
        payment-balance: uint,
        is-active: bool,
        registration-block: uint
    }
)

(define-map energy-trades uint 
    {
        producer: principal,
        consumer: principal,
        energy-amount: uint,
        price-per-kwh: uint,
        trade-block: uint,
        is-completed: bool
    }
)

(define-map governance-proposals uint 
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposal-type: (string-ascii 50),
        new-value: uint,
        yes-votes: uint,
        no-votes: uint,
        start-block: uint,
        end-block: uint,
        is-executed: bool,
        min-participation: uint
    }
)

(define-map proposal-votes {proposal-id: uint, voter: principal} 
    {
        vote: bool,
        voting-power: uint,
        block-height: uint
    }
)

(define-map grid-parameters (string-ascii 50) uint)

;; Private Functions

(define-private (calculate-energy-price)
    (let 
        (
            (production (var-get total-energy-produced))
            (consumption (var-get total-energy-consumed))
            (base-price BASE-ENERGY-PRICE)
        )
        (if (> consumption production)
            ;; High demand - increase price
            (+ base-price (/ (* base-price (- consumption production)) (* production u10)))
            ;; High supply - decrease price but maintain minimum
            (let ((reduced-price (- base-price (/ (* base-price (- production consumption)) (* consumption u10)))))
                (if (< reduced-price (/ base-price u2))
                    (/ base-price u2)
                    reduced-price
                )
            )
        )
    )
)

(define-private (update-grid-stability)
    (let 
        (
            (production (var-get total-energy-produced))
            (consumption (var-get total-energy-consumed))
            (balance-ratio (if (> consumption u0) (/ (* production u100) consumption) u100))
        )
        (if (< balance-ratio GRID-STABILITY-THRESHOLD)
            (var-set grid-emergency-status true)
            (var-set grid-emergency-status false)
        )
        (ok balance-ratio)
    )
)

(define-private (calculate-reputation-score (producer principal))
    (match (map-get? energy-producers producer)
        producer-data
        (let 
            (
                (total-produced (get total-produced producer-data))
                (capacity (get capacity producer-data))
                (blocks-active (- stacks-block-height (get registration-block producer-data)))
            )
            (if (> blocks-active u0)
                (/ (* total-produced u100) (* capacity blocks-active))
                u0
            )
        )
        u0
    )
)

(define-private (is-grid-operator (user principal))
    (is-some (index-of (var-get grid-operators) user))
)

;; Public Functions

;; Energy Producer Management
(define-public (register-producer (capacity uint))
    (let ((producer tx-sender))
        (asserts! (> capacity u0) ERR-INVALID-AMOUNT)
        (asserts! (is-none (map-get? energy-producers producer)) ERR-PRODUCER-EXISTS)
        (map-set energy-producers producer 
            {
                capacity: capacity,
                current-production: u0,
                total-produced: u0,
                reputation-score: u0,
                is-active: true,
                registration-block: stacks-block-height
            }
        )
        (ok true)
    )
)

(define-public (register-consumer (demand uint))
    (let ((consumer tx-sender))
        (asserts! (> demand u0) ERR-INVALID-AMOUNT)
        (asserts! (is-none (map-get? energy-consumers consumer)) ERR-CONSUMER-EXISTS)
        (map-set energy-consumers consumer 
            {
                demand: demand,
                current-consumption: u0,
                total-consumed: u0,
                payment-balance: u0,
                is-active: true,
                registration-block: stacks-block-height
            }
        )
        (ok true)
    )
)

;; Energy Production and Consumption
(define-public (report-energy-production (amount uint))
    (let ((producer tx-sender))
        (match (map-get? energy-producers producer)
            producer-data
            (begin
                (asserts! (get is-active producer-data) ERR-NOT-AUTHORIZED)
                (asserts! (<= amount (get capacity producer-data)) ERR-INVALID-AMOUNT)
                (asserts! (not (var-get grid-emergency-status)) ERR-GRID-EMERGENCY)
                
                (map-set energy-producers producer 
                    (merge producer-data 
                        {
                            current-production: amount,
                            total-produced: (+ (get total-produced producer-data) amount)
                        }
                    )
                )
                (var-set total-energy-produced (+ (var-get total-energy-produced) amount))
                (let ((grid-update (update-grid-stability)))
                    (var-set current-energy-price (calculate-energy-price))
                    (ok amount)
                )
            )
            ERR-NOT-AUTHORIZED
        )
    )
)

(define-public (report-energy-consumption (amount uint))
    (let ((consumer tx-sender))
        (match (map-get? energy-consumers consumer)
            consumer-data
            (begin
                (asserts! (get is-active consumer-data) ERR-NOT-AUTHORIZED)
                (asserts! (<= amount (get demand consumer-data)) ERR-INVALID-AMOUNT)
                (asserts! (not (var-get grid-emergency-status)) ERR-GRID-EMERGENCY)
                
                (map-set energy-consumers consumer 
                    (merge consumer-data 
                        {
                            current-consumption: amount,
                            total-consumed: (+ (get total-consumed consumer-data) amount)
                        }
                    )
                )
                (var-set total-energy-consumed (+ (var-get total-energy-consumed) amount))
                (let ((grid-update (update-grid-stability)))
                    (var-set current-energy-price (calculate-energy-price))
                    (ok amount)
                )
            )
            ERR-NOT-AUTHORIZED
        )
    )
)

;; Energy Trading
(define-public (create-energy-trade (consumer principal) (energy-amount uint))
    (let 
        (
            (producer tx-sender)
            (current-price (var-get current-energy-price))
            (trade-id (+ (var-get proposal-counter) u1))
        )
        (match (map-get? energy-producers producer)
            producer-data
            (begin
                (asserts! (get is-active producer-data) ERR-NOT-AUTHORIZED)
                (asserts! (>= (get current-production producer-data) energy-amount) ERR-INSUFFICIENT-BALANCE)
                (asserts! (is-some (map-get? energy-consumers consumer)) ERR-NOT-AUTHORIZED)
                
                (map-set energy-trades trade-id 
                    {
                        producer: producer,
                        consumer: consumer,
                        energy-amount: energy-amount,
                        price-per-kwh: current-price,
                        trade-block: stacks-block-height,
                        is-completed: false
                    }
                )
                (ok trade-id)
            )
            ERR-NOT-AUTHORIZED
        )
    )
)

;; Governance Functions
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (proposal-type (string-ascii 50)) (new-value uint) (voting-period uint))
    (let 
        (
            (proposer tx-sender)
            (proposal-id (+ (var-get proposal-counter) u1))
            (end-block (+ stacks-block-height voting-period))
        )
        (asserts! (and (>= voting-period MIN-VOTING-PERIOD) (<= voting-period MAX-VOTING-PERIOD)) ERR-INVALID-AMOUNT)
        (asserts! (or (is-some (map-get? energy-producers proposer)) (is-some (map-get? energy-consumers proposer))) ERR-NOT-AUTHORIZED)
        
        (map-set governance-proposals proposal-id 
            {
                proposer: proposer,
                title: title,
                description: description,
                proposal-type: proposal-type,
                new-value: new-value,
                yes-votes: u0,
                no-votes: u0,
                start-block: stacks-block-height,
                end-block: end-block,
                is-executed: false,
                min-participation: u10
            }
        )
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

(define-public (vote-proposal (proposal-id uint) (vote bool))
    (let 
        (
            (voter tx-sender)
            (vote-key {proposal-id: proposal-id, voter: voter})
        )
        (match (map-get? governance-proposals proposal-id)
            proposal
            (begin
                (asserts! (< stacks-block-height (get end-block proposal)) ERR-VOTING-ENDED)
                (asserts! (is-none (map-get? proposal-votes vote-key)) ERR-ALREADY-VOTED)
                (asserts! (or (is-some (map-get? energy-producers voter)) (is-some (map-get? energy-consumers voter))) ERR-NOT-AUTHORIZED)
                
                (let 
                    (
                        (voting-power u1)
                        (updated-yes (if vote (+ (get yes-votes proposal) voting-power) (get yes-votes proposal)))
                        (updated-no (if vote (get no-votes proposal) (+ (get no-votes proposal) voting-power)))
                    )
                    (map-set proposal-votes vote-key 
                        {
                            vote: vote,
                            voting-power: voting-power,
                            block-height: stacks-block-height
                        }
                    )
                    (map-set governance-proposals proposal-id 
                        (merge proposal 
                            {
                                yes-votes: updated-yes,
                                no-votes: updated-no
                            }
                        )
                    )
                    (ok true)
                )
            )
            ERR-PROPOSAL-NOT-FOUND
        )
    )
)

(define-public (execute-proposal (proposal-id uint))
    (match (map-get? governance-proposals proposal-id)
        proposal
        (begin
            (asserts! (>= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-ACTIVE)
            (asserts! (not (get is-executed proposal)) ERR-PROPOSAL-ACTIVE)
            (asserts! (> (get yes-votes proposal) (get no-votes proposal)) ERR-NOT-AUTHORIZED)
            
            ;; Execute proposal based on type
            (if (is-eq (get proposal-type proposal) "energy-price")
                (var-set current-energy-price (get new-value proposal))
                true
            )
            
            (map-set governance-proposals proposal-id 
                (merge proposal {is-executed: true})
            )
            (ok true)
        )
        ERR-PROPOSAL-NOT-FOUND
    )
)

;; Emergency Functions
(define-public (emergency-shutdown)
    (begin
        (asserts! (is-grid-operator tx-sender) ERR-NOT-AUTHORIZED)
        (var-set grid-emergency-status true)
        (ok true)
    )
)

(define-public (resume-grid-operations)
    (begin
        (asserts! (is-grid-operator tx-sender) ERR-NOT-AUTHORIZED)
        (var-set grid-emergency-status false)
        (ok true)
    )
)

;; Read-only Functions
(define-read-only (get-producer-info (producer principal))
    (map-get? energy-producers producer)
)

(define-read-only (get-consumer-info (consumer principal))
    (map-get? energy-consumers consumer)
)

(define-read-only (get-grid-status)
    {
        total-production: (var-get total-energy-produced),
        total-consumption: (var-get total-energy-consumed),
        current-price: (var-get current-energy-price),
        emergency-status: (var-get grid-emergency-status),
        treasury-balance: (var-get dao-treasury)
    }
)

(define-read-only (get-proposal-info (proposal-id uint))
    (map-get? governance-proposals proposal-id)
)

(define-read-only (get-trade-info (trade-id uint))
    (map-get? energy-trades trade-id)
)

(define-read-only (get-current-energy-price)
    (var-get current-energy-price)
)

(define-read-only (is-grid-stable)
    (let 
        (
            (production (var-get total-energy-produced))
            (consumption (var-get total-energy-consumed))
        )
        (if (and (> production u0) (> consumption u0))
            (>= (/ (* production u100) consumption) GRID-STABILITY-THRESHOLD)
            false
        )
    )
)
