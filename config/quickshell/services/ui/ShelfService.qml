pragma Singleton
import QtQml
import QtQuick
import Quickshell
import "../../core"

/**
 * Shelf registry — the single source of truth for bar zones.
 *
 * A shelf is just a descriptor: where it lives, how wide it is, and which
 * plugin location it hosts. ShelfWindow renders every descriptor generically,
 * and the Settings preview is generated from the same list, so the editor can
 * never drift from the running shell.
 *
 * Phase one uses "always" mode only. The mode field is already there so hover
 * and peek shelves can be added later without touching any other component.
 */
Singleton {
  id: svc

  readonly property var defaults: [
    { id: "top", location: "shelf_top", label: "TOP BAR", edge: "top", align: "center",
      mode: "always", width: -1, primary: true, style: "islands" },
    { id: "bl", location: "shelf_bl", label: "BOTTOM LEFT", edge: "bottom", align: "left",
      mode: "always", width: 420, style: "tray" },
    { id: "bc", location: "shelf_bc", label: "BOTTOM CENTER", edge: "bottom", align: "center",
      mode: "always", width: 460, style: "tray", reserve: true },
    { id: "br", location: "shelf_br", label: "BOTTOM RIGHT", edge: "bottom", align: "right",
      mode: "always", width: 420, style: "tray" }
  ]

  readonly property var shelves: _shelves
  readonly property var locations: _shelves.map(function (s) { return s.location })

  property var _shelves: []

  function find(id: string): var {
    for (var i = 0; i < _shelves.length; i++)
      if (_shelves[i].id === id) return _shelves[i]
    return null
  }

  function primary(): var {
    for (var i = 0; i < _shelves.length; i++)
      if (_shelves[i].primary === true) return _shelves[i]
    return _shelves.length ? _shelves[0] : null
  }

  function addShelf(desc: var): void {
    if (!desc || !desc.location || svc.find(desc.id || "")) return
    var next = _shelves.slice()
    next.push(Object.assign({}, desc))
    _commit(next)
  }

  function removeShelf(id: string): void {
    if (id === "top") return // the primary bar is permanent
    var next = _shelves.filter(function (s) { return s.id !== id })
    _commit(next)
  }

  function updateShelf(id: string, patch: var): void {
    var next = _shelves.map(function (s) {
      return s.id === id ? Object.assign({}, s, patch) : s
    })
    _commit(next)
  }

  function setMode(id: string, mode: string): void {
    svc.updateShelf(id, { mode: mode })
  }

  function resetDefaults(): void {
    _commit(JSON.parse(JSON.stringify(defaults)))
  }

  function _commit(next: var): void {
    _shelves = next
    Store.shell.shelves = next
  }

  // Bring forward the old three-zone bar layout into the primary shelf so
  // existing installs keep exactly the same arrangement. Called from the
  // shell's completed hook, by which time Store has finished loading.
  Component.onCompleted: {
    var stored = Store.shell.shelves
    if (!Array.isArray(stored) || stored.length === 0)
      _commit(JSON.parse(JSON.stringify(defaults)))
    else
      _shelves = stored
  }
}
