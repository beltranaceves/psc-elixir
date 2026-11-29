// Canvas cell interaction.
//
// Desktop: clicking anywhere in a cell opens the nearest markdown field.
//
// Mobile (<= 639px): the first tap puts the cell full screen so a cramped grid
// cell can be read comfortably. A second tap opens the field for editing, the
// floating button (or Escape) returns to the grid, and swiping horizontally or
// vertically moves to the neighbouring cell.
const MOBILE_QUERY = "(max-width: 639px)"
const SWIPE_THRESHOLD = 44

// The fullscreen cell is a view state inside the canvas, so it lives in the
// URL fragment: `#cell-<key>`. The fragment is deliberate — LiveView compares
// pathname and search to decide whether a history entry is its own, so a
// fragment change never triggers a server round trip.
const CELL_HASH_PREFIX = "#cell-"

// Only one cell is full screen at a time, so the history entry that stands for
// it is shared between the cells.
let fullscreenHashPushed = false
let popstateBound = false

function cellHash(key) {
  return `${CELL_HASH_PREFIX}${key}`
}

// Back (or any history move) leaves the fullscreen view: collapse the cell.
function bindPopState() {
  if (popstateBound) return
  popstateBound = true

  window.addEventListener("popstate", () => {
    fullscreenHashPushed = false

    const cell = document.querySelector(".canvas-cell.is-expanded")
    if (cell && cell._cellFocus) cell._cellFocus.collapse({ instant: true, history: false })
  })
}

function pushCellHash(key) {
  if (fullscreenHashPushed) return

  const url = new URL(window.location.href)
  url.hash = cellHash(key)
  window.history.pushState({ cell: key }, "", url)
  fullscreenHashPushed = true
}

// Swiping to a neighbouring cell stays in the same history entry: it is the
// same fullscreen view, only a different cell.
function replaceCellHash(key) {
  const url = new URL(window.location.href)
  url.hash = cellHash(key)
  window.history.replaceState({ cell: key }, "", url)
}

// Leaving the fullscreen view drops the fragment again, so the URL is the
// plain canvas URL.
function releaseCellHash() {
  if (fullscreenHashPushed) {
    fullscreenHashPushed = false
    window.history.back()
    return
  }

  const url = new URL(window.location.href)
  if (!url.hash.startsWith(CELL_HASH_PREFIX)) return

  url.hash = ""
  window.history.replaceState(window.history.state, "", url)
}

export default {
  mounted() {
    this.cellKey = this.el.dataset.cellKey || this.el.id.replace("cell-card-", "")
    // Used by neighbouring cells to hand the fullscreen state over.
    this.el._cellFocus = this

    this.handleClick = event => this.onClick(event)
    // Capture phase: it must run before the markdown display's own click
    // listener, which would otherwise open the editor on the first tap.
    this.handleCaptureClick = event => this.onCaptureClick(event)
    this.handleKeydown = event => {
      if (event.key === "Escape" && this.isExpanded()) this.collapse()
    }
    this.handlePointerDown = event => {
      if (event.pointerType !== "touch") this.startSwipe(event)
    }
    this.handlePointerUp = event => {
      if (event.pointerType !== "touch") this.finishSwipe(event)
    }
    this.handleTouchStart = event => this.startSwipe(event)
    this.handleTouchEnd = event => this.finishSwipe(event)

    this.el.addEventListener("click", this.handleCaptureClick, true)
    this.el.addEventListener("click", this.handleClick)
    this.el.addEventListener("pointerdown", this.handlePointerDown)
    this.el.addEventListener("pointerup", this.handlePointerUp)
    this.el.addEventListener("touchstart", this.handleTouchStart, { passive: true })
    this.el.addEventListener("touchend", this.handleTouchEnd, { passive: true })
    document.addEventListener("keydown", this.handleKeydown)

    bindPopState()

    // A deep link opens the cell full screen: /canvas/<id>#cell-r1_c1.
    if (window.location.hash === cellHash(this.cellKey)) {
      this.expand({ history: "none" })
    }

    // A snippet chip can mark a cell before the page renders (?cell=r1_c1);
    // bring it into view so the ring is not left off-screen.
    this.focused = this.el.dataset.cellFocused === "true"
    if (this.focused) this.scrollIntoView()
  },

  updated() {
    const focused = this.el.dataset.cellFocused === "true"
    if (focused && !this.focused) this.scrollIntoView()
    this.focused = focused

    // LiveView patches can rewrite the class attribute; keep the fullscreen
    // state while the user is inside the cell.
    if (this.expandedByPatch && !this.isExpanded()) this.expand({ history: "none" })
  },

  // Bring a cell marked by a snippet link (or a deep link) into view. A
  // hidden tab panel has no offsetParent; when it becomes visible LiveView
  // patches the cell and `updated` runs again.
  scrollIntoView() {
    if (this.el.offsetParent === null) return

    const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches

    requestAnimationFrame(() => {
      this.el.scrollIntoView({
        block: "center",
        inline: "nearest",
        behavior: reduceMotion ? "auto" : "smooth"
      })
    })
  },

  destroyed() {
    this.el.removeEventListener("click", this.handleCaptureClick, true)
    this.el.removeEventListener("click", this.handleClick)
    this.el.removeEventListener("pointerdown", this.handlePointerDown)
    this.el.removeEventListener("pointerup", this.handlePointerUp)
    this.el.removeEventListener("touchstart", this.handleTouchStart)
    this.el.removeEventListener("touchend", this.handleTouchEnd)
    document.removeEventListener("keydown", this.handleKeydown)
    if (this.el._cellFocus === this) delete this.el._cellFocus

    // A fullscreen cell can be destroyed by a LiveView patch — structure
    // editing removed its row. The fullscreen visual dies with the element,
    // but the body scroll lock and the URL fragment would outlive it: drop
    // both, so the user is back on the grid instead of a locked page.
    if (this.isExpanded()) {
      document.body.classList.remove("overflow-hidden")

      if (fullscreenHashPushed) {
        fullscreenHashPushed = false
        const url = new URL(window.location.href)
        if (url.hash.startsWith(CELL_HASH_PREFIX)) {
          url.hash = ""
          window.history.replaceState(window.history.state, "", url)
        }
      }
    }

    clearTimeout(this.closeTimer)
    clearTimeout(this.swipeTimer)
    this.releaseBody()
  },

  onCaptureClick(event) {
    // A swipe ends with a click; swallow it before the display opens editing.
    if (this.suppressClick) {
      this.suppressClick = false
      event.preventDefault()
      event.stopPropagation()
      return
    }

    if (!window.matchMedia(MOBILE_QUERY).matches) return
    if (this.isExpanded()) return
    // A hint's ⓘ button opens its tooltip; it must not expand the cell.
    if (event.target.closest("[data-hint-trigger]")) return

    // First tap: fullscreen only, do not let the display start editing.
    event.preventDefault()
    event.stopPropagation()
    this.expand()
  },

  onClick(event) {
    if (event.target.closest("[data-cell-exit]")) {
      event.preventDefault()
      event.stopPropagation()
      this.collapse()
      return
    }

    if (!window.matchMedia(MOBILE_QUERY).matches) return this.openField(event)
    if (this.isExpanded()) this.openField(event)
  },

  startSwipe(event) {
    this.startPoint = null
    if (!this.isExpanded()) return
    if (event.target.closest("textarea, input, select, button, a")) return

    const point = event.touches ? event.touches[0] : event
    if (!point) return

    this.startPoint = { x: point.clientX, y: point.clientY }
  },

  finishSwipe(event) {
    const start = this.startPoint
    this.startPoint = null
    if (!start || !this.isExpanded()) return

    const point = event.changedTouches ? event.changedTouches[0] : event
    if (!point) return

    const dx = point.clientX - start.x
    const dy = point.clientY - start.y
    if (Math.hypot(dx, dy) < SWIPE_THRESHOLD) return

    const horizontal = Math.abs(dx) > Math.abs(dy)

    // Any deliberate swipe ends with a click event; never treat it as a tap.
    this.suppressClick = true
    setTimeout(() => (this.suppressClick = false), 400)

    // Vertical swipes belong to scrolling when the cell content is taller than
    // the screen; horizontal swipes always navigate.
    if (!horizontal && this.el.scrollHeight > this.el.clientHeight + 4) return

    const delta = horizontal ? (dx < 0 ? 1 : -1) : dy < 0 ? 1 : -1
    // The cell slides away in the direction of the finger; the next one
    // arrives from the opposite edge.
    const direction = horizontal
      ? dx < 0
        ? { out: "left", in: "right" }
        : { out: "right", in: "left" }
      : dy < 0
        ? { out: "top", in: "bottom" }
        : { out: "bottom", in: "top" }

    this.navigate(horizontal ? "column" : "row", delta, direction)
  },

  // Move the fullscreen state to the cell `delta` steps away on one axis.
  navigate(axis, delta, direction) {
    // A bento board has no table rows to walk: the server computes each card's
    // neighbours from its placement and the card carries them as JSON.
    if (this.navigateByNav(axis, delta, direction)) return

    const td = this.el.closest("td")
    const tr = td && td.parentElement
    const tbody = tr && tr.parentElement
    if (!td || !tr || !tbody) return

    const rows = [...tbody.querySelectorAll("tr")]
    const rowIndex = rows.indexOf(tr)
    const columns = [...tr.querySelectorAll("td")]
    const columnIndex = columns.indexOf(td) - 1
    if (columnIndex < 0) return

    const targetRow = rows[axis === "row" ? rowIndex + delta : rowIndex]
    if (!targetRow) return

    const targetCell = [...targetRow.querySelectorAll("td")][
      (axis === "column" ? columnIndex + delta : columnIndex) + 1
    ]
    const target = targetCell && targetCell.querySelector(".canvas-cell")
    if (!target || target === this.el || !target._cellFocus) return

    this.collapse({ swipeOut: direction.out, history: false })
    target._cellFocus.expand({ swipeIn: direction.in, history: "replace" })
  },

  // A card can announce its neighbours (`data-cell-nav`); when it does, the
  // swipe follows them instead of the DOM's row/column geometry. Returns
  // whether a target was found, so a table cell falls back to the old walk.
  navigateByNav(axis, delta, direction) {
    const raw = this.el.dataset.cellNav
    if (!raw) return false

    let nav
    try {
      nav = JSON.parse(raw)
    } catch (_error) {
      return false
    }

    const side =
      axis === "column" ? (delta > 0 ? "right" : "left") : delta > 0 ? "down" : "up"
    const key = nav[side]
    if (!key) return false

    // A second editor pane prefixes its ids; stay on this card's board.
    const prefix = this.el.id.slice(0, this.el.id.indexOf("cell-card-"))
    const target = document.getElementById(`${prefix}cell-card-${key}`)
    if (!target || target === this.el || !target._cellFocus) return false

    this.collapse({ swipeOut: direction.out, history: false })
    target._cellFocus.expand({ swipeIn: direction.in, history: "replace" })
    return true
  },

  isExpanded() {
    return this.el.classList.contains("is-expanded")
  },

  expand({ swipeIn = null, history = "push" } = {}) {
    document.querySelectorAll(".canvas-cell.is-expanded").forEach(cell => {
      if (cell === this.el) return
      // A cell that is sliding out keeps its frame until its animation ends.
      if ([...cell.classList].some(name => name.startsWith("is-swipe-out-"))) return
      cell.classList.remove("is-expanded", "is-closing")
    })

    this.el.classList.remove("is-closing", "is-settled")
    this.el.classList.add("is-expanded")

    if (swipeIn) {
      const swipeClass = `is-swipe-in-${swipeIn}`
      this.el.classList.add(swipeClass)

      // When the slide-in finishes, park the cell in a settled state: dropping
      // the class would otherwise re-trigger the fullscreen animation.
      const settle = event => {
        if (event && event.target !== this.el) return
        this.el.removeEventListener("animationend", settle)
        if (!this.el.classList.contains(swipeClass)) return
        this.el.classList.remove(swipeClass)
        this.el.classList.add("is-settled")
      }

      this.el.addEventListener("animationend", settle)
      clearTimeout(this.swipeTimer)
      this.swipeTimer = setTimeout(settle, 300)
    }

    this.expandedByPatch = true
    document.body.classList.add("overflow-hidden")
    this.el.scrollTop = 0

    // The fullscreen view is part of the URL, so Back returns to the canvas
    // instead of leaving it.
    if (history === "push") pushCellHash(this.cellKey)
    else if (history === "replace") replaceCellHash(this.cellKey)
  },

  collapse({ instant = false, swipeOut = null, history = true } = {}) {
    if (!this.isExpanded()) return

    this.expandedByPatch = false

    if (instant) {
      this.finishCollapse()
    } else if (swipeOut) {
      // Slide out in the direction of the finger, then drop the fullscreen frame.
      this.el.classList.add(`is-swipe-out-${swipeOut}`)
      clearTimeout(this.closeTimer)
      this.closeTimer = setTimeout(() => {
        this.el.classList.remove(`is-swipe-out-${swipeOut}`)
        this.finishCollapse()
      }, 170)
    } else {
      // Play the exit animation, then drop the fullscreen class.
      this.el.classList.add("is-closing")
      this.closeTimer = setTimeout(() => {
        this.el.classList.remove("is-closing")
        this.finishCollapse()
      }, 140)
    }

    // Closing the fullscreen view also ends editing.
    if (document.activeElement && this.el.contains(document.activeElement)) {
      document.activeElement.blur()
    }

    if (history) releaseCellHash()
  },

  finishCollapse() {
    this.el.classList.remove("is-expanded", "is-settled")
    this.releaseBody()
  },

  releaseBody() {
    if (document.querySelectorAll(".canvas-cell.is-expanded").length === 0) {
      document.body.classList.remove("overflow-hidden")
    }
  },

  openField(event) {
    // A colour picker is a control, not a place to start editing the cell: a
    // click inside it (including its padding) must not open the field behind
    // the panel, or its synthetic click would dismiss the panel.
    if (event.target.closest("textarea, input, select, button, a, [data-color-picker]")) return

    const openField = wrapper => {
      const display = wrapper && wrapper.querySelector(".md-render")
      // A hidden display means the field is already open for editing.
      if (display && !display.classList.contains("hidden")) display.click()
    }

    const inside = event.target.closest("[data-field-wrapper]")
    if (inside) return openField(inside)

    const wrappers = [...this.el.querySelectorAll("[data-field-wrapper]")]
    if (wrappers.length === 0) return

    const nearest = wrappers.reduce((best, wrapper) => {
      const rect = wrapper.getBoundingClientRect()
      const distance = Math.abs((rect.top + rect.bottom) / 2 - event.clientY)
      return !best || distance < best.distance ? { wrapper, distance } : best
    }, null)

    openField(nearest.wrapper)
  },
}