(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u101))
(define-constant ERR_VOTING_ENDED (err u102))
(define-constant ERR_VOTING_ACTIVE (err u103))
(define-constant ERR_ALREADY_VOTED (err u104))
(define-constant ERR_INSUFFICIENT_TOKENS (err u105))
(define-constant ERR_PROPOSAL_NOT_PASSED (err u106))
(define-constant ERR_ALREADY_EXECUTED (err u107))
(define-constant ERR_INVALID_DURATION (err u108))
(define-constant ERR_CANNOT_DELEGATE_TO_SELF (err u109))
(define-constant ERR_DELEGATION_NOT_FOUND (err u110))

(define-constant ERR_INVALID_CATEGORY (err u111))
(define-constant ERR_INVALID_PRIORITY (err u112))

(define-constant ERR_VETO_WINDOW_CLOSED (err u113))
(define-constant ERR_VETO_NOT_FOUND (err u114))
(define-constant ERR_ALREADY_VETOED (err u115))
(define-constant ERR_PROPOSAL_VETOED (err u116))

(define-data-var veto-window-blocks uint u144)
(define-data-var veto-threshold-percent uint u67)

(define-data-var category-counter-technical uint u0)
(define-data-var category-counter-treasury uint u0)
(define-data-var category-counter-governance uint u0)
(define-data-var category-counter-community uint u0)

(define-data-var proposal-counter uint u0)
(define-data-var min-tokens-to-propose uint u1000)
(define-data-var voting-duration uint u1440)

(define-map proposals
  uint
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposer: principal,
    start-block: uint,
    end-block: uint,
    yes-votes: uint,
    no-votes: uint,
    executed: bool,
    execution-payload: (optional (string-ascii 200))
  }
)

(define-map votes
  { proposal-id: uint, voter: principal }
  { vote: bool, tokens: uint }
)

(define-map member-tokens
  principal
  uint
)

(define-map proposal-voters
  { proposal-id: uint, voter: principal }
  bool
)

(define-public (initialize-member (member principal) (tokens uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (ok (map-set member-tokens member tokens))
  )
)

(define-public (add-tokens (member principal) (tokens uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (let ((current-tokens (default-to u0 (map-get? member-tokens member))))
      (ok (map-set member-tokens member (+ current-tokens tokens)))
    )
  )
)

(define-public (create-proposal 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (execution-payload (optional (string-ascii 200)))
)
  (let (
    (proposer-tokens (default-to u0 (map-get? member-tokens tx-sender)))
    (proposal-id (+ (var-get proposal-counter) u1))
    (current-block stacks-block-height)
  )
    (asserts! (>= proposer-tokens (var-get min-tokens-to-propose)) ERR_INSUFFICIENT_TOKENS)
    (map-set proposals proposal-id {
      title: title,
      description: description,
      proposer: tx-sender,
      start-block: current-block,
      end-block: (+ current-block (var-get voting-duration)),
      yes-votes: u0,
      no-votes: u0,
      executed: false,
      execution-payload: execution-payload
    })
    (var-set proposal-counter proposal-id)
    (ok proposal-id)
  )
)
(define-public (vote (proposal-id uint) (support bool))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (voter-tokens (default-to u0 (map-get? member-tokens tx-sender)))
    (current-block stacks-block-height)
    (has-voted (default-to false (map-get? proposal-voters { proposal-id: proposal-id, voter: tx-sender })))
  )
    (asserts! (> voter-tokens u0) ERR_INSUFFICIENT_TOKENS)
    (asserts! (not has-voted) ERR_ALREADY_VOTED)
    (asserts! (>= current-block (get start-block proposal)) ERR_VOTING_ACTIVE)
    (asserts! (< current-block (get end-block proposal)) ERR_VOTING_ENDED)
    
    (map-set votes { proposal-id: proposal-id, voter: tx-sender } { vote: support, tokens: voter-tokens })
    (map-set proposal-voters { proposal-id: proposal-id, voter: tx-sender } true)
    
    (if support
      (map-set proposals proposal-id (merge proposal { yes-votes: (+ (get yes-votes proposal) voter-tokens) }))
      (map-set proposals proposal-id (merge proposal { no-votes: (+ (get no-votes proposal) voter-tokens) }))
    )
    (ok true)
  )
)
(define-public (execute-proposal (proposal-id uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (current-block stacks-block-height)
  )
    (asserts! (>= current-block (get end-block proposal)) ERR_VOTING_ACTIVE)
    (asserts! (not (get executed proposal)) ERR_ALREADY_EXECUTED)
    (asserts! (> (get yes-votes proposal) (get no-votes proposal)) ERR_PROPOSAL_NOT_PASSED)
    
    (map-set proposals proposal-id (merge proposal { executed: true }))
    (ok true)
  )
)

(define-public (set-voting-duration (new-duration uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (> new-duration u0) ERR_INVALID_DURATION)
    (ok (var-set voting-duration new-duration))
  )
)

(define-public (set-min-tokens-to-propose (new-min uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (ok (var-set min-tokens-to-propose new-min))
  )
)

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-member-tokens (member principal))
  (default-to u0 (map-get? member-tokens member))
)

(define-read-only (get-proposal-count)
  (var-get proposal-counter)
)

(define-read-only (get-voting-duration)
  (var-get voting-duration)
)

(define-read-only (get-min-tokens-to-propose)
  (var-get min-tokens-to-propose)
)

(define-read-only (has-voted (proposal-id uint) (voter principal))
  (default-to false (map-get? proposal-voters { proposal-id: proposal-id, voter: tx-sender }))
)

(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (let ((current-block stacks-block-height))
               (and (>= current-block (get start-block proposal))
                    (< current-block (get end-block proposal))))
    false
  )
)

(define-read-only (is-proposal-passed (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (and (>= stacks-block-height (get end-block proposal))
                  (> (get yes-votes proposal) (get no-votes proposal)))
    false
  )
)

(define-read-only (get-proposal-results (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal (ok {
      yes-votes: (get yes-votes proposal),
      no-votes: (get no-votes proposal),
      total-votes: (+ (get yes-votes proposal) (get no-votes proposal)),
      passed: (> (get yes-votes proposal) (get no-votes proposal)),
      executed: (get executed proposal)
    })
    ERR_PROPOSAL_NOT_FOUND
  )
)



(define-map delegations
  principal
  principal
)

(define-map delegation-power
  principal
  uint
)

(define-public (delegate-voting-power (delegate principal))
  (let (
    (delegator-tokens (get-member-tokens tx-sender))
    (current-delegate-power (default-to u0 (map-get? delegation-power delegate)))
  )
    (asserts! (not (is-eq tx-sender delegate)) ERR_CANNOT_DELEGATE_TO_SELF)
    (asserts! (> delegator-tokens u0) ERR_INSUFFICIENT_TOKENS)
    
    (match (map-get? delegations tx-sender)
      old-delegate (map-set delegation-power old-delegate 
                     (- (default-to u0 (map-get? delegation-power old-delegate)) delegator-tokens))
      true
    )
    
    (map-set delegations tx-sender delegate)
    (map-set delegation-power delegate (+ current-delegate-power delegator-tokens))
    (ok true)
  )
)

(define-public (undelegate-voting-power)
  (let (
    (delegator-tokens (get-member-tokens tx-sender))
  )
    (match (map-get? delegations tx-sender)
      delegate (begin
        (map-delete delegations tx-sender)
        (map-set delegation-power delegate 
          (- (default-to u0 (map-get? delegation-power delegate)) delegator-tokens))
        (ok true)
      )
      ERR_DELEGATION_NOT_FOUND
    )
  )
)

(define-public (vote-with-delegation (proposal-id uint) (support bool))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (voter-tokens (get-member-tokens tx-sender))
    (delegated-power (default-to u0 (map-get? delegation-power tx-sender)))
    (total-voting-power (+ voter-tokens delegated-power))
    (current-block stacks-block-height)
    (has-voted (default-to false (map-get? proposal-voters { proposal-id: proposal-id, voter: tx-sender })))
  )
    (asserts! (> total-voting-power u0) ERR_INSUFFICIENT_TOKENS)
    (asserts! (not has-voted) ERR_ALREADY_VOTED)
    (asserts! (>= current-block (get start-block proposal)) ERR_VOTING_ACTIVE)
    (asserts! (< current-block (get end-block proposal)) ERR_VOTING_ENDED)
    
    (map-set votes { proposal-id: proposal-id, voter: tx-sender } 
      { vote: support, tokens: total-voting-power })
    (map-set proposal-voters { proposal-id: proposal-id, voter: tx-sender } true)
    
    (if support
      (map-set proposals proposal-id 
        (merge proposal { yes-votes: (+ (get yes-votes proposal) total-voting-power) }))
      (map-set proposals proposal-id 
        (merge proposal { no-votes: (+ (get no-votes proposal) total-voting-power) }))
    )
    (ok total-voting-power)
  )
)

(define-read-only (get-delegate (delegator principal))
  (map-get? delegations delegator)
)

(define-read-only (get-delegation-power (delegate principal))
  (default-to u0 (map-get? delegation-power delegate))
)

(define-read-only (get-total-voting-power (member principal))
  (+ (get-member-tokens member) (get-delegation-power member))
)


(define-map proposal-categories
  uint
  uint
)

(define-map proposal-priorities
  uint
  uint
)

(define-map category-proposals
  { category: uint, index: uint }
  uint
)

(define-public (categorize-proposal (proposal-id uint) (category uint) (priority uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (current-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender (get proposer proposal)) ERR_NOT_AUTHORIZED)
    (asserts! (< current-block (get start-block proposal)) ERR_VOTING_ACTIVE)
    (asserts! (and (<= category u3) (>= category u0)) ERR_INVALID_CATEGORY)
    (asserts! (and (<= priority u3) (>= priority u0)) ERR_INVALID_PRIORITY)
    
    (map-set proposal-categories proposal-id category)
    (map-set proposal-priorities proposal-id priority)
    
    (let ((category-count (get-category-count category)))
      (map-set category-proposals { category: category, index: category-count } proposal-id)
      (update-category-counter category)
    )
    (ok true)
  )
)

(define-private (update-category-counter (category uint))
  (if (is-eq category u0)
    (var-set category-counter-technical (+ (var-get category-counter-technical) u1))
    (if (is-eq category u1)
      (var-set category-counter-treasury (+ (var-get category-counter-treasury) u1))
      (if (is-eq category u2)
        (var-set category-counter-governance (+ (var-get category-counter-governance) u1))
        (var-set category-counter-community (+ (var-get category-counter-community) u1))
      )
    )
  )
)

(define-private (get-category-count (category uint))
  (if (is-eq category u0)
    (var-get category-counter-technical)
    (if (is-eq category u1)
      (var-get category-counter-treasury)
      (if (is-eq category u2)
        (var-get category-counter-governance)
        (var-get category-counter-community)
      )
    )
  )
)

(define-read-only (get-proposal-category (proposal-id uint))
  (map-get? proposal-categories proposal-id)
)

(define-read-only (get-proposal-priority (proposal-id uint))
  (map-get? proposal-priorities proposal-id)
)

(define-read-only (get-proposals-by-category (category uint))
  (let ((count (get-category-count category)))
    (map get-proposal-from-category-index (list u0 u1 u2 u3 u4))
  )
)

(define-private (get-proposal-from-category-index (index uint))
  (map-get? category-proposals { category: u0, index: index })
)

(define-read-only (get-category-counts)
  {
    technical: (var-get category-counter-technical),
    treasury: (var-get category-counter-treasury),
    governance: (var-get category-counter-governance),
    community: (var-get category-counter-community)
  }
)


(define-map proposal-vetos
  uint
  {
    veto-votes: uint,
    veto-end-block: uint,
    is-vetoed: bool
  }
)

(define-map veto-voters
  { proposal-id: uint, voter: principal }
  bool
)

(define-public (initiate-veto (proposal-id uint))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (voter-tokens (get-member-tokens tx-sender))
    (current-block stacks-block-height)
    (veto-end (+ current-block (var-get veto-window-blocks)))
  )
    (asserts! (>= current-block (get end-block proposal)) ERR_VOTING_ACTIVE)
    (asserts! (not (get executed proposal)) ERR_ALREADY_EXECUTED)
    (asserts! (> (get yes-votes proposal) (get no-votes proposal)) ERR_PROPOSAL_NOT_PASSED)
    (asserts! (> voter-tokens u0) ERR_INSUFFICIENT_TOKENS)
    (asserts! (is-none (map-get? proposal-vetos proposal-id)) (err u117))
    
    (map-set proposal-vetos proposal-id {
      veto-votes: voter-tokens,
      veto-end-block: veto-end,
      is-vetoed: false
    })
    (map-set veto-voters { proposal-id: proposal-id, voter: tx-sender } true)
    (ok true)
  )
)

(define-public (vote-veto (proposal-id uint))
  (let (
    (veto-info (unwrap! (map-get? proposal-vetos proposal-id) ERR_VETO_NOT_FOUND))
    (voter-tokens (get-member-tokens tx-sender))
    (current-block stacks-block-height)
    (has-voted (default-to false (map-get? veto-voters { proposal-id: proposal-id, voter: tx-sender })))
  )
    
    (asserts! (< current-block (get veto-end-block veto-info)) ERR_VETO_WINDOW_CLOSED)
    (asserts! (not has-voted) ERR_ALREADY_VOTED)
    (asserts! (> voter-tokens u0) ERR_INSUFFICIENT_TOKENS)
    
    (let ((new-veto-votes (+ (get veto-votes veto-info) voter-tokens)))
      (map-set proposal-vetos proposal-id 
        (merge veto-info { veto-votes: new-veto-votes }))
      (map-set veto-voters { proposal-id: proposal-id, voter: tx-sender } true)
      (ok new-veto-votes)
    )
  )
)

(define-public (finalize-veto (proposal-id uint))
  (let (
    (veto-info (unwrap! (map-get? proposal-vetos proposal-id) ERR_VETO_NOT_FOUND))
    (current-block stacks-block-height)
  )
    (asserts! (>= current-block (get veto-end-block veto-info)) ERR_VETO_WINDOW_CLOSED)
    (asserts! (not (get is-vetoed veto-info)) ERR_ALREADY_VETOED)
    
    (let ((veto-passed (>= (* (get veto-votes veto-info) u100) 
                           (* (calculate-total-member-tokens) (var-get veto-threshold-percent)))))
      (map-set proposal-vetos proposal-id 
        (merge veto-info { is-vetoed: veto-passed }))
      (ok veto-passed)
    )
  )
)

(define-private (calculate-total-member-tokens)
  u10000
)

(define-read-only (get-veto-info (proposal-id uint))
  (map-get? proposal-vetos proposal-id)
)

(define-read-only (is-proposal-vetoed (proposal-id uint))
  (match (map-get? proposal-vetos proposal-id)
    veto-info (get is-vetoed veto-info)
    false
  )
)

(define-map vote-snapshots
  { proposal-id: uint, voter: principal, snapshot-id: uint }
  {
    vote-type: bool,
    tokens: uint,
    block-height: uint,
    timestamp: uint
  }
)

(define-map vote-change-count
  { proposal-id: uint, voter: principal }
  uint
)

(define-map proposal-snapshot-metadata
  uint
  {
    total-snapshots: uint,
    last-snapshot-block: uint
  }
)

(define-public (change-vote (proposal-id uint) (new-vote bool))
  (let (
    (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    (voter-tokens (default-to u0 (map-get? member-tokens tx-sender)))
    (current-block stacks-block-height)
    (has-voted (default-to false (map-get? proposal-voters { proposal-id: proposal-id, voter: tx-sender })))
    (change-count (default-to u0 (map-get? vote-change-count { proposal-id: proposal-id, voter: tx-sender })))
    (old-vote-data (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
  )
    (asserts! (> voter-tokens u0) ERR_INSUFFICIENT_TOKENS)
    (asserts! has-voted ERR_PROPOSAL_NOT_FOUND)
    (asserts! (< current-block (get end-block proposal)) ERR_VOTING_ENDED)
    
    (let (
      (old-vote-value (get vote (unwrap! old-vote-data ERR_PROPOSAL_NOT_FOUND)))
      (old-tokens (get tokens (unwrap! old-vote-data ERR_PROPOSAL_NOT_FOUND)))
      (snapshot-id (+ change-count u1))
    )
      (asserts! (not (is-eq old-vote-value new-vote)) (err u200))
      
      (map-set vote-snapshots 
        { proposal-id: proposal-id, voter: tx-sender, snapshot-id: snapshot-id }
        { vote-type: new-vote, tokens: voter-tokens, block-height: current-block, timestamp: stacks-block-height }
      )
      
      (map-set vote-change-count { proposal-id: proposal-id, voter: tx-sender } snapshot-id)
      
      (map-set votes { proposal-id: proposal-id, voter: tx-sender } { vote: new-vote, tokens: voter-tokens })
      
      (if old-vote-value
        (map-set proposals proposal-id (merge proposal { yes-votes: (- (get yes-votes proposal) old-tokens) }))
        (map-set proposals proposal-id (merge proposal { no-votes: (- (get no-votes proposal) old-tokens) }))
      )
      
      (if new-vote
        (map-set proposals proposal-id (merge proposal { yes-votes: (+ (get yes-votes proposal) voter-tokens) }))
        (map-set proposals proposal-id (merge proposal { no-votes: (+ (get no-votes proposal) voter-tokens) }))
      )
      
      (ok snapshot-id)
    )
  )
)

(define-read-only (get-vote-history (proposal-id uint) (voter principal))
  (let ((total-changes (default-to u0 (map-get? vote-change-count { proposal-id: proposal-id, voter: voter }))))
    (ok { 
      total-changes: total-changes,
      current-vote: (map-get? votes { proposal-id: proposal-id, voter: voter })
    })
  )
)

(define-read-only (get-vote-snapshot (proposal-id uint) (voter principal) (snapshot-id uint))
  (map-get? vote-snapshots { proposal-id: proposal-id, voter: voter, snapshot-id: snapshot-id })
)