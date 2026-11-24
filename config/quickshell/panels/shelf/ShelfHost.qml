import QtQuick
import Quickshell
import "../../services"

/**
 * Instantiates a ShelfWindow on every screen for one shelf descriptor.
 * Index-based lookup avoids Repeater role scoping issues with JS array models.
 */
Item {
  id: host
  property int shelfIndex: -1

  readonly property var shelf: ShelfService.shelves[host.shelfIndex] || ({})

  Variants {
    model: Quickshell.screens

    ShelfWindow {
      shelf: host.shelf
    }
  }
}
