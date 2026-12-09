pragma Singleton
import QtQuick

// Test stand-in for Omarchy's bar tokens (Quattro defaults).
QtObject {
  property QtObject bar: QtObject {
    property int iconSlot: 27
    property int iconCanvas: 16
    property int iconSize: 12
  }
}
