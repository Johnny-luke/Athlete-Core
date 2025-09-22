;; Athlete Core Performance Tracking Smart Contract
;; Built on Stacks Blockchain using Clarity

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ATHLETE-NOT-FOUND (err u101))
(define-constant ERR-INVALID-DATA (err u102))
(define-constant ERR-ALREADY-REGISTERED (err u103))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u104))

;; Data variables
(define-data-var total-athletes uint u0)

;; Data maps
(define-map athletes
    { athlete-id: principal }
    {
        name: (string-ascii 50),
        sport: (string-ascii 30),
        registration-block: uint,
        is-verified: bool,
        total-sessions: uint
    }
)

(define-map performance-data
    { athlete-id: principal, session-id: uint }
    {
        timestamp: uint,
        heart-rate-avg: uint,
        heart-rate-max: uint,
        calories-burned: uint,
        distance-covered: uint, ;; in meters
        duration: uint, ;; in seconds
        workout-type: (string-ascii 30),
        intensity-level: uint, ;; 1-10 scale
        recovery-time: uint ;; in seconds
    }
)

(define-map biometric-data
    { athlete-id: principal, timestamp: uint }
    {
        weight: uint, ;; in kg * 100 (for decimal precision)
        body-fat: uint, ;; percentage * 100
        muscle-mass: uint, ;; in kg * 100
        resting-heart-rate: uint,
        blood-pressure-systolic: uint,
        blood-pressure-diastolic: uint,
        hydration-level: uint ;; percentage * 100
    }
)

(define-map reputation-scores
    { athlete-id: principal }
    {
        consistency-score: uint, ;; 0-1000
        performance-score: uint, ;; 0-1000
        improvement-score: uint, ;; 0-1000
        total-reputation: uint, ;; 0-3000
        last-updated: uint
    }
)

(define-map session-counters
    { athlete-id: principal }
    { counter: uint }
)

;; Achievement system
(define-map achievements
    { athlete-id: principal, achievement-type: (string-ascii 30) }
    {
        earned-at: uint,
        description: (string-ascii 100),
        reputation-bonus: uint
    }
)

;; Public functions

;; Register new athlete
(define-public (register-athlete (name (string-ascii 50)) (sport (string-ascii 30)))
            (let 
        (
            (athlete-id tx-sender)
            (current-block stacks-block-height)
        )
        (asserts! (is-none (map-get? athletes { athlete-id: athlete-id })) ERR-ALREADY-REGISTERED)
        (asserts! (> (len name) u0) ERR-INVALID-DATA)
        (asserts! (> (len sport) u0) ERR-INVALID-DATA)
        
        (map-set athletes 
            { athlete-id: athlete-id }
            {
                name: name,
                sport: sport,
                registration-block: current-block,
                is-verified: false,
                total-sessions: u0
            }
        )
        
        (map-set reputation-scores
            { athlete-id: athlete-id }
            {
                consistency-score: u100,
                performance-score: u100,
                improvement-score: u100,
                total-reputation: u300,
                last-updated: current-block
            }
        )
        
        (map-set session-counters
            { athlete-id: athlete-id }
            { counter: u0 }
        )
        
        (var-set total-athletes (+ (var-get total-athletes) u1))
        (ok true)
    )
)

;; Record performance data
(define-public (record-performance 
    (heart-rate-avg uint)
    (heart-rate-max uint) 
    (calories-burned uint)
    (distance-covered uint)
    (duration uint)
    (workout-type (string-ascii 30))
    (intensity-level uint)
    (recovery-time uint))
    (let
        (
            (athlete-id tx-sender)
            (session-counter (default-to { counter: u0 } (map-get? session-counters { athlete-id: athlete-id })))
            (new-session-id (+ (get counter session-counter) u1))
            (current-block stacks-block-height)
        )
        (asserts! (is-some (map-get? athletes { athlete-id: athlete-id })) ERR-ATHLETE-NOT-FOUND)
        (asserts! (and (>= intensity-level u1) (<= intensity-level u10)) ERR-INVALID-DATA)
        (asserts! (> duration u0) ERR-INVALID-DATA)
        
        (map-set performance-data
            { athlete-id: athlete-id, session-id: new-session-id }
            {
                timestamp: current-block,
                heart-rate-avg: heart-rate-avg,
                heart-rate-max: heart-rate-max,
                calories-burned: calories-burned,
                distance-covered: distance-covered,
                duration: duration,
                workout-type: workout-type,
                intensity-level: intensity-level,
                recovery-time: recovery-time
            }
        )
        
        (map-set session-counters
            { athlete-id: athlete-id }
            { counter: new-session-id }
        )
        
        ;; Update athlete total sessions
        (match (map-get? athletes { athlete-id: athlete-id })
            athlete-data (map-set athletes
                { athlete-id: athlete-id }
                (merge athlete-data { total-sessions: new-session-id }))
            false
        )
        
        ;; Update reputation after recording performance
        (try! (update-reputation-score athlete-id))
        
        (ok new-session-id)
    )
)

;; Record biometric data
(define-public (record-biometrics
    (weight uint)
    (body-fat uint)
    (muscle-mass uint)
    (resting-heart-rate uint)
    (bp-systolic uint)
    (bp-diastolic uint)
    (hydration-level uint))
            (let
        (
            (athlete-id tx-sender)
            (current-block stacks-block-height)
        )
        (asserts! (is-some (map-get? athletes { athlete-id: athlete-id })) ERR-ATHLETE-NOT-FOUND)
        (asserts! (> weight u0) ERR-INVALID-DATA)
        (asserts! (<= body-fat u10000) ERR-INVALID-DATA) ;; max 100%
        
        (map-set biometric-data
            { athlete-id: athlete-id, timestamp: current-block }
            {
                weight: weight,
                body-fat: body-fat,
                muscle-mass: muscle-mass,
                resting-heart-rate: resting-heart-rate,
                blood-pressure-systolic: bp-systolic,
                blood-pressure-diastolic: bp-diastolic,
                hydration-level: hydration-level
            }
        )
        
        (ok true)
    )
)

;; Update reputation score (internal calculation)
(define-public (update-reputation-score (athlete-id principal))
    (let
        (
            (athlete-data (unwrap! (map-get? athletes { athlete-id: athlete-id }) ERR-ATHLETE-NOT-FOUND))
            (current-reputation (default-to 
                { consistency-score: u100, performance-score: u100, improvement-score: u100, total-reputation: u300, last-updated: u0 }
                (map-get? reputation-scores { athlete-id: athlete-id })))
            (total-sessions (get total-sessions athlete-data))
            (current-block stacks-block-height)
        )
        
        ;; Calculate consistency score based on session frequency
        (let
            (
                (consistency-score (calculate-consistency-score total-sessions current-block (get registration-block athlete-data)))
                (performance-score (calculate-performance-score athlete-id total-sessions))
                (improvement-score (calculate-improvement-score athlete-id))
                (total-reputation (+ consistency-score (+ performance-score improvement-score)))
            )
            
            (map-set reputation-scores
                { athlete-id: athlete-id }
                {
                    consistency-score: consistency-score,
                    performance-score: performance-score,
                    improvement-score: improvement-score,
                    total-reputation: total-reputation,
                    last-updated: current-block
                }
            )
            
            (ok total-reputation)
        )
    )
)

;; Award achievement
(define-public (award-achievement 
    (athlete-id principal) 
    (achievement-type (string-ascii 30))
    (description (string-ascii 100))
    (reputation-bonus uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? athletes { athlete-id: athlete-id })) ERR-ATHLETE-NOT-FOUND)
        
        (map-set achievements
            { athlete-id: athlete-id, achievement-type: achievement-type }
            {
                earned-at: stacks-block-height,
                description: description,
                reputation-bonus: reputation-bonus
            }
        )
        
        ;; Add bonus to reputation
        (match (map-get? reputation-scores { athlete-id: athlete-id })
            current-rep (map-set reputation-scores
                { athlete-id: athlete-id }
                (merge current-rep { 
                    total-reputation: (+ (get total-reputation current-rep) reputation-bonus),
                    last-updated: stacks-block-height 
                }))
            false
        )
        
        (ok true)
    )
)

;; Read-only functions

;; Get athlete info
(define-read-only (get-athlete-info (athlete-id principal))
    (map-get? athletes { athlete-id: athlete-id })
)

;; Get performance data for specific session
(define-read-only (get-performance-data (athlete-id principal) (session-id uint))
    (map-get? performance-data { athlete-id: athlete-id, session-id: session-id })
)

;; Get latest biometric data
(define-read-only (get-biometric-data (athlete-id principal) (timestamp uint))
    (map-get? biometric-data { athlete-id: athlete-id, timestamp: timestamp })
)

;; Get reputation score
(define-read-only (get-reputation-score (athlete-id principal))
    (map-get? reputation-scores { athlete-id: athlete-id })
)

;; Get achievement
(define-read-only (get-achievement (athlete-id principal) (achievement-type (string-ascii 30)))
    (map-get? achievements { athlete-id: athlete-id, achievement-type: achievement-type })
)

;; Get total athletes
(define-read-only (get-total-athletes)
    (var-get total-athletes)
)

;; Private helper functions

;; Helper function to get minimum of two uints
(define-private (min-uint (a uint) (b uint))
    (if (<= a b) a b)
)

;; Helper function to get maximum of two uints
(define-private (max-uint (a uint) (b uint))
    (if (>= a b) a b)
)

;; Calculate consistency score based on workout frequency
(define-private (calculate-consistency-score (total-sessions uint) (current-block uint) (registration-block uint))
    (let
        (
            (blocks-since-registration (- current-block registration-block))
            (expected-sessions (/ blocks-since-registration u1440)) ;; Assuming daily workouts (1440 blocks per day)
        )
        (if (> expected-sessions u0)
            (min-uint u1000 (* (/ total-sessions expected-sessions) u1000))
            u100
        )
    )
)

;; Calculate performance score based on recent performance metrics
(define-private (calculate-performance-score (athlete-id principal) (total-sessions uint))
    (if (> total-sessions u0)
        (let
            (
                ;; Get recent performance data (simplified calculation)
                (recent-performance (map-get? performance-data { athlete-id: athlete-id, session-id: total-sessions }))
            )
            (match recent-performance
                perf-data
                    (let
                        (
                            (intensity-score (* (get intensity-level perf-data) u100))
                            (duration-score (min-uint u500 (/ (get duration perf-data) u60))) ;; Max 500 for duration
                        )
                        (min-uint u1000 (+ intensity-score duration-score))
                    )
                u200 ;; Default score if no recent data
            )
        )
        u100 ;; Base score for new athletes
    )
)

;; Calculate improvement score (simplified version)
(define-private (calculate-improvement-score (athlete-id principal))
    ;; This would compare recent vs older performance metrics
    ;; Simplified to return a base score for now
    u300
)