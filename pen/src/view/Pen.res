// The entry of the package. `Pen.save(pad)` and the other simple names of a host come from
// `Host` (Anna, 2026-12-29). `rescript.json` names this file in "namespace-entry", so it
// lists each other module: `Pen.Pad`, `Pen.File` and the rest are for special work. A new
// module goes in the list: `Entry.test.res` checks it.

include Host

// Each module of the package.

module Area = Area
module Around = Around
module Backdrop = Backdrop
module Board = Board
module Brush = Brush
module Carve = Carve
module Case = Case
module Check = Check
module Color = Color
module Curve = Curve
module Effect = Effect
module Export = Export
module File = File
module Frame = Frame
module Freeze = Freeze
module Gesture = Gesture
module Ink = Ink
module Layers = Layers
module Lines = Lines
module Look = Look
module Mix = Mix
module Nib = Nib
module Pad = Pad
module Pages = Pages
module Palette = Palette
module Pile = Pile
module Region = Region
module Ribbon = Ribbon
module Ribbons = Ribbons
module Rings = Rings
module Rtree = Rtree
module Symbols = Symbols
module Tip = Tip
module Tray = Tray
module Tune = Tune
module Viewing = Viewing
module Webp = Webp
module Wet = Wet
module Zone = Zone

module Browser = Browser
module Canvas = Canvas
module Carried = Carried
module Gl = Gl
module GlKeeps = GlKeeps
module Host = Host
module Icon = Icon
module Painter = Painter
module Preview = Preview
module RingsView = RingsView
module Saving = Saving
module ScribbleView = ScribbleView
module TipGpu = TipGpu
module TipShaders = TipShaders
module TrayView = TrayView
module Viewer = Viewer
module WetGpu = WetGpu
module ZoneView = ZoneView

module Font = Font
module Hershey = Hershey
module LatinModern = LatinModern
module Outline = Outline
module Smooth = Smooth
module Written = Written
