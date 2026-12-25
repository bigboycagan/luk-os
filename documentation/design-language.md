# Design language

LUK OS follows Apple's interface design principles: how an interface responds,
moves, uses depth and sets type. It does not copy the look of macOS. No Apple
fonts, icons, artwork, window buttons, Dock or menu bar are used.

Values live in [`branding/tokens.json`](../branding/tokens.json). Components
read them from there and do not define their own.

## Rules every component is reviewed against

1. **Respond on press.** Controls change on pointer-down, not on release.
2. **Follow the pointer.** Sliders, panels and workspace swipes track one to one
   from the point where they were grabbed.
3. **Any motion can be interrupted.** It restarts from what is on screen and
   keeps its speed. Input is never blocked while something moves.
4. **Springs, without bounce.** Damping is 1.0. Only a flick or throw may use
   0.8, because the person supplied the momentum.
5. **Things return where they came from.** The launcher grows from its button
   and closes back into it; quick settings does the same from the tray.
6. **Material means layer.** Only floating surfaces are translucent, and never
   one on top of another. Text on them is brighter and slightly heavier.
7. **Hierarchy from weight, size and spacing together.** Large text is set
   tighter, small text slightly looser.
8. **One accent.** Icy blue marks the primary action, selection and focus. It is
   not decoration.
9. **Simple, not empty.** The common path is shown first, details one level down.
10. **Forgiving.** Prefer undo. Ask for confirmation only when something cannot
    be reversed.
11. **Accessible by default.** Reduced motion becomes a short cross-fade,
    reduced transparency becomes a solid surface, higher contrast adds borders.
    Everything works with a keyboard and with larger text.

## Colour

Near-black background, graphite surfaces, icy blue accent. `tests/` computes the
contrast of every text and surface pair: at least 4.5:1 for text and 3:1 for
the accent as a control.

## Type

Inter for the interface and JetBrains Mono for code. Both are open source and
may be redistributed. Apple's San Francisco may not be used on Linux.

## Springs in Qt

The tokens store damping ratio and response time. A spring with mass 1 needs
`stiffness = (2π / response)²` and `damping = 4π · ratio / response`. Qt's
`SpringAnimation` uses its own units, so Phase 4 begins by writing and testing
one shared spring type instead of tuning numbers in each component.

KWin's window animations are mostly time-based. Where they cannot be interrupted
cleanly they are kept short, and this limit is documented, not hidden.
