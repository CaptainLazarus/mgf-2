---
marp: true
theme: default
paginate: true
size: 16:9
title: Fragment Parsing
description: How the head-driven fragment parser works
style: |
  section {
    font-family: "Inter", "Arial", sans-serif;
    color: #172033;
    background: #f8fafc;
    padding: 52px 68px;
  }
  section.lead {
    justify-content: center;
    text-align: center;
    background: #173f5f;
    color: white;
  }
  section.lead h1, section.lead h2 { color: white; }
  h1 { color: #173f5f; }
  h2 { color: #20639b; }
  strong { color: #c43d52; }
  code { background: #e8eef5; }
  pre { font-size: 0.68em; }
  blockquote { border-left: 6px solid #3caea3; color: #314158; }
  .columns { display: grid; grid-template-columns: 1fr 1fr; gap: 36px; }
  .why { background: #e8f5f2; border-left: 6px solid #3caea3; padding: 14px 18px; }
  .pipeline { display: flex; flex-direction: column; align-items: center; gap: 2px; font-size: 0.65em; }
  .pipeline .node { text-align: center; width: 85%; padding: 5px 12px; background: #e8eef5; border-radius: 6px; }
  .pipeline .arrow { text-align: center; line-height: 1; color: #20639b; }
  .chart-grid { display: table; width: 100%; table-layout: fixed; border-collapse: collapse; border-top: 2px solid #b5c4d4; border-bottom: 2px solid #b5c4d4; font-size: 0.8em; }
  .chart-grid th, .chart-grid td { text-align: center; padding: 14px; border: 1px solid #b5c4d4; }
  .chart-grid thead th { border-bottom: 2px solid #b5c4d4; }
  .chart-grid .full-span { background: #d7eee7; color: #173f5f; font-weight: 700; }
  .overview { display: flex; flex-direction: column; align-items: center; gap: 4px; font-size: 0.70em; }
  .overview .node { box-sizing: border-box; width: 100%; padding: 8px 18px; border-radius: 7px; background: #e8eef5; }
  .overview .arrow { line-height: 1; color: #20639b; }
  .overview .loop { background: #e8f5f2; border: 2px solid #3caea3; }
  .overview .loop-body { display: grid; grid-template-columns: 1fr 1fr; align-items: center; gap: 14px; margin-top: 8px; font-size: 0.85em; }
  .overview .loop-back { text-align: center; border: 1px solid #3caea3; border-radius: 6px; padding: 9px; }
  .head-progress { display: table; width: 100%; table-layout: fixed; border-collapse: collapse; font-size: 0.65em; }
  .head-progress th, .head-progress td { border: 1px solid #b5c4d4; padding: 12px; text-align: center; }
  .head-progress th { background: #e8eef5; }
  .head-progress .complete { background: #d7eee7; }
  .head-progress small { display: block; margin-top: 6px; }
  .hcover-layout { display: grid; grid-template-columns: 320px 1fr; align-items: center; gap: 36px; }
  .hcover-diagram { position: relative; overflow: hidden; width: 283px; height: 314px; background: white; margin: 0 auto; }
  .hcover-diagram img { position: absolute; max-width: none; width: 289px; height: 320px; left: -3px; top: -3px; }
  .hcover-explanation { font-size: 0.82em; }
  .hcover-explanation p { margin: 14px 0; }
  .hcover-note { font-size: 0.72em; margin-top: 12px; line-height: 1.5; }
  .projection-card { background: #e8eef5; border-radius: 8px; padding: 16px 20px; font-size: 0.76em; }
  .projection-card h3 { margin: 0 0 12px; }
  .projection-card pre { font-size: 0.95em; background: white; padding: 14px; }
  .projection-card p { margin: 12px 0 0; }
  .projection-note { font-size: 0.72em; margin-top: 18px; }
  .formula-card { background: #e8eef5; border: 1px solid #b5c4d4; border-radius: 8px; padding: 14px 18px; }
  .formula-card h3 { margin: 0 0 8px; }
  .formula-card .katex-display { margin: 0.45em 0; }
  .queue-expansions { display: flex; flex-direction: column; gap: 14px; }
  .step { color: #c43d52; font-weight: 700; }
---

<!-- _class: lead -->

# Fragment Parsing

## How the algorithm works

---

<!-- _class: lead -->

# 1. What is the problem?

---

# Standard parsing assumes complete input

Normal parsers ask:

> Does the start symbol derive this entire input?

Our input may begin and end inside an unknown construct.

Our question is instead:

> Which nonterminals can derive this fragment?

Missing context may lie outside the fragment’s boundaries.

```c
(rx_ring->vsi->type == ICE_VSI_PF &&
```

---

# Running example

<div class="columns">
<div>

### Recursive, ambiguous grammar

```text
E -> E [+] E
E -> E [*] E
E -> [id]
```

Brackets mark each production's head.
No precedence or associativity is imposed.

</div>
<div>

### Observed fragment

```text
+ id *
```

### Two possible structures

```text
(<E> + id) * <E>
<E> + (id * <E>)
```

`<E>` marks missing boundary context.
Both structures preserve `+ id *`.

</div>
</div>

---

<!-- _class: lead -->

# 2. How does the algorithm handle it?

---

# The complete pipeline

<div class="overview">
<div class="node">1. Transform the grammar into an <strong>H-Cover</strong></div>
<div class="arrow">↓</div>
<div class="node">2. Seed the chart with <strong>observed tokens</strong>, <strong>epsilon items</strong>, and <strong>initial boundary items</strong>.</div>
<div class="arrow">↓</div>
<div class="node loop">3. Grow the chart
<div class="loop-body">
<div>a. <strong>Project</strong> Symbols<br>b. <strong>Expand</strong> Productions<br>c. <strong>Infer</strong> Boundary</div>
<div class="loop-back">↻ <strong>Process</strong> an <strong>item</strong> from the queue.<br><strong>Enqueue</strong> newly <strong>discovered</strong> items<br>Repeat <strong>until</strong> the queue is <strong>empty</strong>.</div>
</div>
</div>
<div class="arrow">↓</div>
<div class="node">4. Extract roots and <strong>reconstruct trees</strong><br>Take complete nonterminals at T[0,n] and reconstruct trees from backpointers.</div>
</div>

---

# The chart

`T[i,j]` stores H-items covering tokens `i+1 ... j`.

**Input:** token 1: `+` · token 2: `id` · token 3: `*`

<table class="chart-grid">
<thead><tr><th>Start i / End j</th><th>1</th><th>2</th><th>3</th></tr></thead>
<tbody>
<tr><th>0</th><td>T[0,1]</td><td>T[0,2]</td><td class="full-span">T[0,3]<br><small>Full fragment span</small></td></tr>
<tr><th>1</th><td class="unused">—</td><td>T[1,2]</td><td>T[1,3]</td></tr>
<tr><th>2</th><td class="unused">—</td><td class="unused">—</td><td>T[2,3]</td></tr>
</tbody>
</table>

Each insertion also stores a derivation backpointer.

---

<!-- _class: lead -->

# 3. The H-cover

## Projection, left expansion, right expansion

---

# H-items: progress around the head

For `E -> E [+] E`, start at the head `+`

<div class="hcover-layout">
<div style="text-align: center;">
<img src="paper/images/h_cover.svg" alt="Labelled H-cover progression: increasing t expands right, decreasing s expands left; partial-item labels identify each state.">
</div>
<div class="hcover-explanation">
<p><strong>Move right:</strong> cover the right E.<br>The right boundary <code>t</code> increases from 2 to 3.</p>
<p><strong>Move down:</strong> cover the left E.<br>The left boundary <code>s</code> decreases from 1 to 0.</p>
<p><strong>Complete Production:</strong> both neighbours are covered.<br>The production completes as <code>E</code>.</p>
</div>
</div>

<div class="hcover-note">
<code>P(r,s,t)</code> is a nonterminal in the transformed H-cover grammar, associated with production <code>r</code>.<br>
For <code>E -> E + E</code>, the numbered symbols are <strong>(E,1), (+,2), (E,3)</strong>.<br>
It represents symbols <code>s+1</code> through <code>t</code>; for example, <code>P(+,1,2)</code> represents just <code>+</code>.
</div>

---

# H-cover for the running example

```text
E -> E [+] E
project             P(+,1,2) -> +
left                P(+,0,2) -> E · P(+,1,2)
left (complete)     E -> E · P(+,1,3)
right               P(+,1,3) -> P(+,1,2) · E
right (complete)    E -> P(+,0,2) · E

E -> E [*] E     (same pattern, with * as head)

E -> [id]
project             Complete(E) -> id
```

---

# Projection

Projection is a **unary H-cover relation**: when the production's head is present,
creates the smallest H-item that contains that head. It does not consume either
neighbour of the head.

```text
S -> [A] B    ⇒    P(r,0,1) -> Complete(A)
S -> [A]      ⇒    Complete(S) -> Complete(A)
E -> E [+] E  ⇒    P(+,1,2) -> +
```

The first and second examples differ only in whether the original production
has neighbours still to be covered. The transformed relation is unary in both
cases.

<div class="projection-note">
Nullable preprocessing also derives unary H-cover relations:
<code>X -> A · Y</code> or <code>X -> Y · A</code>, with <code>A =>* ε</code>, contributes <code>X -> Y</code>.
Runtime unary closure only looks up relations of this final form.
</div>

---

# Left expansion

Consume the symbol to the immediate left of the covered window.

```text
P(r,s,t) -> X(s+1) · P(r,s+1,t)
```

For the example production `E -> E + E`:

```text
P(+,0,2) -> E · P(+,1,2)
E        -> E · P(+,1,3)
```

In the chart, the two children must occupy adjacent spans:

```text
X in T[i',i]   +   item in T[i,j]   ⇒   result in T[i',j]
```

---

# Right expansion

Consume the symbol to the immediate right of the covered window.

```text
P(r,s,t) -> P(r,s,t-1) · X(t)
```

For the example production `E -> E + E`:

```text
P(+,1,3) -> P(+,1,2) · E
E        -> P(+,0,2) · E
```

In the chart:

```text
item in T[i,j]   +   X in T[j,j']   ⇒   result in T[i,j']
```

---

# Partial and complete H-items

<div class="columns">
<div class="projection-card">
<h3>Partial H-item</h3>
<pre>S -> [A] B

P(r,0,1) -> Complete(A)</pre>
<p>Finding <code>A</code> creates <code>P(r,0,1)</code>, a new H-cover nonterminal.</p>
<p><strong>Still needed:</strong> the right-hand <code>B</code>.</p>
</div>
<div class="projection-card">
<h3>Complete H-item</h3>
<pre>S -> [A]

Complete(S) -> Complete(A)</pre>
<p>Finding <code>A</code> immediately completes the production for <code>S</code>.</p>
<p><strong>Nothing else is needed</strong> for this production.</p>
</div>
</div>

<div class="projection-note">
<em>"Complete" refers to the fact that this specific production is covered for a given span; it does not mean that the overall parse is finished.</em>
</div>


---

<!-- _class: lead -->

# 4. Each step (and why it exists)

---
<!-- _class: lead -->

# Part 1 : Initialisation

---

# Step 1: seed epsilon items

<div class="columns">
<div style="text-align: center;">
<img src="paper/images/epsilon_seed.svg" alt="Epsilon production items placed in diagonal chart cells" style="height: 400px; width: auto;">
</div>
<div>
An explicit epsilon production contributes a zero-width item to every cell along the diagonal.

```text
For A -> ε, T[i,i] contains Complete(A)
```

<div class="why">
<strong>Why?</strong> Nullable non-terminals occupy zero input width but can still participate in expansions.
</div>
</div>
</div>

---

# Step 2: seed observed terminals

<div class="columns">
<div style="text-align: center;">
<img src="paper/images/head_seed.svg" alt="Terminal seed items placed in one-token chart cells" style="height: 400px; width: auto;">
</div>

<div>

A head terminal seeds its projection, creating an anchor in the one-token cell `T[i-1,i]`; later expansions can grow the item to the left or right.

<div class="why">
<strong>Why?</strong> Later expansions can grow the seeded H-item to the left or right.
</div>

</div>
</div>

---

# Step 3: seed the fragment boundaries

At the fragment boundaries, one sibling may lie outside the observed input.

<div class="columns">
<div style="text-align: center;">
<img src="paper/images/boundry_seed.svg" alt="Boundary seeding with virtual left and right siblings" style="height: auto; width: auto;">
</div>
<div class="why">
<strong>Why?</strong> If the boundary token =/= head, projection and expansion isn't possible for any production whose head lies outside the input.
</div>
</div>

---

# Seeding pseudocode: items and terminals

<div class="columns">
<div class="projection-card">
<h3>Epsilon items</h3>

```text
for each explicit production A -> ε:
    for i in 0..n:
        T[i,i] ←  T[i,i] ∪ {(Complete(A), ε)}
        if Complete(A) was newly added:
            enqueue (Complete(A), i, i)
```
</div>
<div class="projection-card">
<h3>Observed terminals</h3>

```text
for each input token at position i (1 ... n):
    token ←  input[i-1]
    for each H-cover projection X -> token:
        T[i-1,i] ←  T[i-1,i] ∪ {(X, token)}
        if X was newly added:
            enqueue (X, i-1, i)
```
</div>
</div>

---

# Seeding pseudocode: fragment boundaries

<div class="columns">
<div class="projection-card">
<h3>Left boundary</h3>

```text
left_boundary(T, cover, input):
    first ←  input[0]

    for each right expansion X -> Y Z:
        if Z matches first or Z is in T[0,1]:
            T[0,1] ←  T[0,1] ∪
                {(X, <Y> + Z)}
            if X was newly added:
                enqueue (X, 0, 1)

    for each left expansion X -> Y Z:
        if Z is in T[0,1]:
            T[0,1] ←  T[0,1] ∪
                {(X, <Y> + Z)}
            if X was newly added:
                enqueue (X, 0, 1)
```
</div>
<div class="projection-card">
<h3>Right boundary</h3>

```text
right_boundary(T, cover, input):
    last ←  input[n-1]

    for each left expansion X -> Y Z:
        if Y matches last or Y is in T[n-1,n]:
            T[n-1,n] ←  T[n-1,n] ∪
                {(X, Y + <Z>)}
            if X was newly added:
                enqueue (X, n-1, n)

    for each right expansion X -> Y Z:
        if Y is in T[n-1,n]:
            T[n-1,n] ←  T[n-1,n] ∪
                {(X, Y + <Z>)}
            if X was newly added:
                enqueue (X, n-1, n)
```
</div>
</div>

---
<!-- _class: lead -->

# Part 2 : The Queue

---

# Step 4: Unary closure

<div class="columns">
<div>

$$
\begin{array}{rcll}
H_u & = & H_p \cup H_n & \\[0.7em]
H_p & : & X \to Y & \text{designated head} \\[0.7em]
H_n & : &
\begin{cases}
X \to A \cdot Y \\
X \to Y \cdot A
\end{cases}
& A \Rightarrow^* \varepsilon
\end{array}
$$

</div>
<div>

$$
\frac{
  X \to Y \in H_u
  \qquad
  Y \in T[i,j]
}{
  X \in T[i,j]
}
$$

</div>
</div>

<div class="why">

**Why?** They all derive the same span `[i,j]` since unit productions consume no symbols.

</div>

---

# Step 5a: left expansion

<div class="formula-card">

$$
\frac{
  X \to A \cdot Y \in H_L
  \qquad A \in T[i',i]
  \qquad Y \in T[i,j]
}{
  X \in T[i',j]
}
$$
</div>
<br>
`A` is the required left sibling: either a matching terminal or an H-item in `T[i',i]`.
<br><br>
<div class="why">

**Why?** Grow the head-anchored item leftward from span `[i,j]` to `[i',j]`.

</div>

---

# Step 5b: right expansion

<div class="formula-card">

$$
\frac{
  X \to Y \cdot A \in H_R
  \qquad Y \in T[i,j]
  \qquad A \in T[j,j']
}{
  X \in T[i,j']
}
$$
</div>
<br>
`A` is the required right sibling: either a matching terminal or an H-item in `T[j,j']`.
<br><br>
<div class="why">

**Why?** Grow the head-anchored item rightward from span `[i,j]` to `[i,j']`.

</div>

---

# Step 6a: reverse-left expansion

The left sibling arrives after the head-containing item has already been processed. The sibling now triggers the same combination.

<div class="formula-card">

$$
\frac{
  X \to A \cdot Y \in H_L
  \qquad
  \underbrace{A \in T[i',i]}_{\text{newly dequeued}}
  \qquad
  \underbrace{Y \in T[i,j]}_{\text{already present}}
}{
  X \in T[i',j]
}
$$
</div>
<br>
<div class="why">

**Why?** Recover the combination missed when `Y` was processed before its left sibling existed.

</div>

---

# Step 6b: reverse-right expansion

The right sibling arrives after the head-containing item has already been processed. The sibling now triggers the same combination.

<div class="formula-card">

$$
\frac{
  X \to Y \cdot A \in H_R
  \qquad
  \underbrace{Y \in T[i,j]}_{\text{already present}}
  \qquad
  \underbrace{A \in T[j,j']}_{\text{newly dequeued}}
}{
  X \in T[i,j']
}
$$
</div>
<br>
<div class="why">

**Why?** Forward and reverse expansion together make the result independent of queue insertion order.

</div>

---

# Step 7: subsumption blocking

<div class="columns">
<div style="text-align: center;">
<img src="paper/images/subsumption_block.svg" alt="Two expansion orders reach the same completed H-item; the redundant crossing route is blocked" style="height: 370px; width: auto;">
</div>
<div>

Starting from the head `+`, both expansion orders reach `E + E`:

```text
right, then left
left, then right
```

- **Green:** one route establishes the result.
- **Red:** the crossing route is redundant and is blocked.

<div class="why">
<strong>Why?</strong> Preserve genuine grammar ambiguity while suppressing duplicate derivations of the same analysis.
</div>

</div>
</div>

---

# Step 7: the blocking condition

The two paths differ only in expansion order:

<div class="formula-card">

$$
Y \xrightarrow{\;R\;} Y_R \xrightarrow{\;L\;} X
\qquad
Y \xrightarrow{\;L\;} Y_L \xrightarrow{\;R\;} X
$$

$$
L(R(Y)) = R(L(Y)) = X
$$

</div>

---

# Step 8: L-Reduce and R-Reduce

Boundary seeding only handles the first and last one-token cells. Edge-touching items may appear later.

```text
L-Reduce: climb items in T[0,k] by assuming missing left siblings

R-Reduce: climb items in T[k,n] by assuming missing right siblings
```

Extend larger boundary spans with missing context.

<div class="why">

**Why?** Boundary seeding handles only the edge tokens.

</div>

---

# Step 9: infer roots

Read the full-span cell `T[0,n]`:

```text
Complete(A)
    root = A

P(r,s,t)
    root          = lhs(r)
    missing left  = symbols 1 ... s of production r
    missing right = symbols t+1 ... end of production r
```

<div class="why">

**Why?** A partial H-item can cover the entire observed fragment while the uncovered RHS symbols lie outside it.

</div>

---

# Step 10: reconstruct trees

Follow derivation backpointers from each root candidate:

```text
E                         E
├── E                     ├── <E>
│   ├── <E>               ├── +
│   ├── +                 └── E
│   └── E                     ├── E
│       └── id                │   └── id
├── *                         ├── *
└── <E>                       └── <E>
```

---

# Complete trace (1/2)

**Input:** $+\; id\; *$

1. **Seed the heads:**
   1. $+ \to P(+,1,2)$ in $T[0,1]$
   2. $id \to Complete(E)$ in $T[1,2]$
   3. $* \to P(*,1,2)$ in $T[2,3]$.
2. **Fill the missing boundaries:**
   1. $P(+,0,2)$ in $T[0,1]$
   1. $P(*,1,3)$ in $T[2,3]$.
3. **Combine with the centre:**
   1. $Complete(E)$ in both $T[0,2]$ and $T[1,3]$.

---

# Complete trace (2/2)

**Input:** $+\; id\; *$

4. **Complete the full span:**
   1. $Complete(E)$ in $T[0,3]$ with two derivations.
5. **Follow the backpointers** to obtain the two trees shown earlier.

Both trees preserve every observed token.

---

<!-- _class: lead -->

# Appendix

## Pseudocode

---

# Chart-filling pseudocode

```text
fill_chart(grammar, input):
    cover  ←  compile_h_cover(grammar)
    T      ←  empty (n+1) × (n+1) chart
    agenda ←  empty queue

    seed_epsilons(T, agenda)
    seed_terminals(T, agenda)
    seed_left_and_right_boundaries(T, cover, agenda)
    process_agenda(T, cover, agenda)

    for k = 1 ... n, while T[0,n] is empty:
        perform one L-Reduce frontier step on T[0,k-1]
        process_agenda(T, cover, agenda)

    if T[0,n] is still empty:
        for k = n-1 ... 0:
            perform one R-Reduce frontier step on T[k+1,n]
            process_agenda(T, cover, agenda)

        perform final frontier passes on T[0,n]
        process_agenda(T, cover, agenda)
    return T
```

---

# Agenda processing pseudocode

```text
process_agenda(T, cover, agenda):
    while agenda is not empty:
        (item, i, j) ←  pop(agenda)

        project(item, T[i,j])              // where permitted
        epsilon_project(item, T[i,j])

        expand_left(item, spans ending at i)
        expand_right(item, spans starting at j)

        reverse_right(item, compatible earlier left items)
        reverse_left(item, compatible later right items)

        enqueue every newly discovered item
```

Only newly inserted items enter the agenda. Subsumption blocking prevents
repeating equivalent expansion routes. The finite chart and finite H-item set
make the agenda process terminate.

---

# L-Reduce pseudocode

```text
l_reduce(T, cover, agenda, k):
    cell ← T[0,k-1]

    frontier_bfs(cell, find_left_expansions):
        // Assume the required left sibling is outside the fragment.
        // The known item is the right child.
        infer each resulting item in cell

    frontier_bfs(cell, find_right_expansions_by_right):
        // Also close the frontier using right-child matches already
        // present in earlier cells.
        combine compatible left items with the known right item

    enqueue every newly inferred item in agenda
```

`frontier_bfs` repeatedly processes newly discovered items in the same
frontier cell. It stops when that cell gains no new H-items. The ordinary
agenda then propagates those items rightward through the fragment.

---

# R-Reduce pseudocode

```text
r_reduce(T, cover, agenda, k, n):
    cell ← T[k+1,n]

    frontier_bfs(cell, find_right_expansions):
        // Assume the required right sibling is outside the fragment.
        // The known item is the left child.
        infer each resulting item in cell

    frontier_bfs(cell, find_left_expansions_by_left):
        // Also close the frontier using left-child matches already
        // present in later cells.
        combine the known left item with compatible right items

    enqueue every newly inferred item in agenda
```

After each reduce step, `process_agenda` runs again. This is what allows
items inferred at the left or right boundary to expand back towards `T[0,n]`.

---

# Thank You !

## By CL

<!-- _class: lead -->
