class_name UiTokens
extends RefCounted
## Design-system tokens (docs/design-system.md) for code-built UI until the Theme resource exists.

const BG_PAPER: Color = Color("#FFF6E5")
const BG_SKY: Color = Color("#CFE6F2")
const INK: Color = Color("#3B3A36")
const ACCENT_SUN: Color = Color("#F4B942")
const ACCENT_LEAF: Color = Color("#6BAA75")
const ACCENT_SKY: Color = Color("#4F8FC7")
const SIZE_TITLE: int = 96
const SIZE_SUBTITLE: int = 48
const SIZE_BODY: int = 32
const MOTION_TRANSITION: float = 0.35

## The wood, linen and embroidery screens (album, doors, pause, parents). They wait for the parent's yes.
static var crafted: bool = false
