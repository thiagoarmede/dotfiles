---
name: statechart
description: "Draw how a feature works as Mermaid statecharts: the screens and states a person sees, what moves them between states, and where the app talks to the backend. A visualization aid for plans, reviews, and handoffs; it checks nothing. Use for /statechart."
disable-model-invocation: true
---

# Statechart

Draw a feature's flows as Mermaid `stateDiagram-v2` charts, in the operator's words, so a reader understands how the feature behaves without reading the code.

A chart here is a picture, not a model. Do not write TLA+, Lean, invariants, or any proof, and do not claim a chart proves anything. It shows the behavior you read from the design, the plan, or the code.

## Gather

Before drawing, collect the behavior from whatever exists:

- **Design** (Paper, Figma, screenshots): every screen and every variant of a screen, such as loading, empty, error, done, or first use. Each variant is a state or a sub-state.
- **Plan or brief**: what the person does, what the app decides, and what it asks the backend.
- **Code**, when it exists: the state type, the events or actions that change it, and the calls to the backend. When the code and the design disagree, draw the code and list the disagreement in the hand-off.

## Split into charts

Draw one chart per flow that a reader can understand on its own. Each chart answers one question, and its title says that question in plain words, such as "Como a tela Hoje decide o que mostrar" or "What happens while a session runs".

Split when:

- two parts change for different reasons, such as data loading and navigation between days;
- one part runs inside another and has its own steps, such as a session inside a screen;
- a chart would pass 20 arrows.

Link split charts by name: a state in one chart can say it opens another, such as `Em execução (ver chart 3)`.

## Write the chart

Use `stateDiagram-v2`. Keep ids short and ASCII; put the readable name in a label.

```mermaid
stateDiagram-v2
  direction LR
  state "Carregando" as loading
  state "Rotina de hoje" as ready
  state "Sem conexão" as offline
  state decide <<choice>>

  [*] --> loading: você abre o app
  loading --> decide: o servidor responde
  loading --> offline: a chamada falha
  decide --> ready: [o plano tem rotina hoje]
  decide --> rest: [dia de descanso]
  offline --> loading: você toca Tentar de novo

  class loading blue
  class ready, rest teal
  class offline orange
```

- **States** are what the person sees or what the app waits for: "Carregando", "Rotina pela metade", "Salvando o resultado". Never a variable name.
- **Arrows** say what happens: the person acts ("você toca Começar"), time passes ("o dia vira"), or the backend answers ("o servidor responde"). Put a condition in brackets: `[ainda faltam alongamentos]`.
- **Choices**: when data decides the next state, draw a `<<choice>>` state and put each condition on its outgoing arrow.
- **Parent states** group sub-states of one screen or one phase: `state "Hoje" as today { ... }`. Use `--` inside a parent state for parts that change independently at the same time, such as a timer and a level picker.
- **Backend calls**: when the reader is a developer, name the call where it happens, as an arrow label (`você conclui o último → session.finish`) or a `note right of X`. Keep code names only for the interface the chart explains.
- **Start and end**: every chart starts at `[*]`. Draw `--> [*]` only where the flow truly ends, such as leaving the screen.
- **Colors** group phases. Use `class <id> <color>` lines with `blue`, `orange`, `purple`, `yellow`, `teal`, `tan`, or `pink`, one color per phase, and say what each color means under the chart. Do not write `classDef` lines; the theme supplies the colors.

Never put `;` in a label or note: Mermaid reads it as the end of a statement and splits the text into stray states. Use a comma or `·`.

Write labels in the operator's language. When the operator writes in Portuguese, the charts are in Portuguese.

## Check the chart

Before showing a chart, read it as the reader would:

- Every state is reachable from `[*]`.
- Every state other than an end has a way out, including error and loading states.
- Every screen or variant from the design appears in some chart, or the hand-off says why not.
- No two states show the same thing; merge them.
- It renders: run the render script below on it. A syntax error fails the run.

## Render

```sh
<skill dir>/scripts/render.mjs CHART.mmd [CHART2.mmd ...] [--html PAGE.html] [--title "Page title"]
```

It needs Node 20 or later. The first run installs the Mermaid renderer Pele (`pele@1.9.0`) into `~/.cache/statechart` and needs network access. For each `.mmd` file it writes an `.svg` beside it, themed by [references/theme.css](references/theme.css) and following the viewer's light or dark mode. With `--html`, it also writes one page with every chart, each under the first `%% title:` comment in its file, or the file name.

Keep `.mmd` and rendered files in a scratch folder unless the operator wants them in the repo.

## Show and hand off

- Show each chart as a `mermaid` code block, preceded by its title question and followed by one line per color.
- When the host can show HTML or images, also show the rendered page or SVGs, especially for charts too wide to read as text.
- Add a short table mapping states to the design frames or code they come from, when there is a design or code.
- List what the charts leave out, such as analytics, retries inside a single call, or flows drawn elsewhere, and any disagreement between design and code.
