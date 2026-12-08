// The few parts of Rapier that the world needs, typed. Only `RapierWorld`
// reads this module.

type vec = {x: float, y: float}
type world
type body
type collider
type shape
type bodyDesc
type soft
type softDesc

@module("@dimforge/rapier2d-simd-compat") @scope("default") external init: unit => promise<unit> = "init"

@module("@dimforge/rapier2d-simd-compat") @scope("default") @new external world: vec => world = "World"
@set external setGravity: (world, vec) => unit = "gravity"
@set external setTimestep: (world, float) => unit = "timestep"
@send external step: world => unit = "step"
@send external free: world => unit = "free"

@module("@dimforge/rapier2d-simd-compat") @scope(("default", "RigidBodyDesc"))
external dynamic: unit => bodyDesc = "dynamic"
@send external at: (bodyDesc, float, float) => bodyDesc = "setTranslation"
@send external speed: (bodyDesc, float, float) => bodyDesc = "setLinvel"
@send external spin: (bodyDesc, float) => bodyDesc = "setAngvel"
@send external createBody: (world, bodyDesc) => body = "createRigidBody"
@send external removeBody: (world, body) => unit = "removeRigidBody"
@send external place: body => vec = "translation"
@send external rotation: body => float = "rotation"
@send external massOf: body => float = "mass"
@send external inertia: body => float = "principalInertia"
@send external center: body => vec = "worldCom"
@send external speedOf: body => vec = "linvel"
@send external spinOf: body => float = "angvel"
/** An impulse at a point. The body wakes up. */
@send external impulse: (body, vec, vec, @as(json`true`) _) => unit = "applyImpulseAtPoint"

/** None when the points have no area. */
@module("@dimforge/rapier2d-simd-compat") @scope(("default", "ColliderDesc")) @return(nullable)
external hull: Float32Array.t => option<shape> = "convexHull"
@module("@dimforge/rapier2d-simd-compat") @scope(("default", "ColliderDesc"))
external box: (float, float) => shape = "cuboid"
@send external shapeAt: (shape, float, float) => shape = "setTranslation"
@send external bounce: (shape, float) => shape = "setRestitution"
@send external friction: (shape, float) => shape = "setFriction"
@send external addShape: (world, shape, body) => collider = "createCollider"
@send external addStill: (world, shape) => collider = "createCollider"
@module("@dimforge/rapier2d-simd-compat") @scope(("default", "ColliderDesc"))
external ball: float => shape = "ball"
/** Half its length without its two ends, along `y`, and its radius. */
@module("@dimforge/rapier2d-simd-compat") @scope(("default", "ColliderDesc"))
external capsule: (float, float) => shape = "capsule"
@send external turned: (shape, float) => shape = "setRotation"
/** A fast body does not go through a thin one. */
@send external careful: (bodyDesc, @as(json`true`) _) => bodyDesc = "setCcdEnabled"
@send external setWeight: (body, float, @as(json`true`) _) => unit = "setGravityScale"
@send external setBodySpeed: (body, vec, @as(json`true`) _) => unit = "setLinvel"
@send external enable: (body, bool) => unit = "setEnabled"
@send external shapeOf: (body, @as(0) _) => collider = "collider"

/** Where two shapes touch. */
type contact
@send external touching: (world, collider, collider => unit) => unit = "contactPairsWith"
@send external contacts: (world, collider, collider, contact => unit) => unit = "contactPair"
@send external normal: contact => vec = "normal"
@send external count: contact => int = "numSolverContacts"
@send external point: (contact, int) => vec = "solverContactPoint"
@send external gap: (contact, int) => float = "solverContactDist"

@send external removeShape: (world, collider, bool) => unit = "removeCollider"

/** A grid of particles filled with triangles: its center, half its size, and
 * the particles on each side. */
@module("@dimforge/rapier2d-simd-compat") @scope(("default", "SoftBodyDesc"))
external grid: (vec, vec, int, int) => softDesc = "grid"
@send external mass: (softDesc, float) => softDesc = "setMass"
/** The room around the body where it already touches. */
@send external radius: (softDesc, float) => softDesc = "setParticleRadius"
/** An elastic material, such as rubber: how stiff it is, how much it keeps its
 * area (0.5 at most), and its damping. */
type material
@module("@dimforge/rapier2d-simd-compat") @scope("default") @new
external material: unit => material = "SoftBodyMaterial"
@set external setStiff: (material, float) => unit = "youngModulus"
@set external setFirm: (material, float) => unit = "poissonRatio"
@set external setDamping: (material, float) => unit = "elasticDampingRatio"
@send external made: (softDesc, material) => softDesc = "setMaterial"
@send external matching: (softDesc, bool) => softDesc = "setShapeMatching"
/** The elastic cells, and the solver of the whole body. */
@send external rubber: (softDesc, @as(2) _) => softDesc = "setCellModel"
@send external fem: (softDesc, @as(1) _) => softDesc = "setSolver"
@send external surface: (softDesc, shape) => softDesc = "setSurfaceCollider"
@send external noSurface: softDesc => softDesc = "setNoSurfaceCollider"
@send external weight: (softDesc, float) => softDesc = "setGravityScale"
@send external createSoft: (world, softDesc) => soft = "createSoftBody"
@send external removeSoft: (world, soft) => unit = "removeSoftBody"
@send @return(nullable) external surfaceOf: (soft, @as(0) _) => option<collider> = "meshCollider"
@send external enableSoft: (soft, bool) => unit = "setEnabled"
@send external centerOf: soft => vec = "centerOfMass"
@send external particles: soft => Float32Array.t = "particlePositions"
@send external speeds: soft => Float32Array.t = "particleVelocities"
@send external wakes: soft => unit = "wakeUp"
@send external setSpeed: (soft, int, vec) => unit = "setParticleVelocity"
/** The particles of each triangle, three by three. */
@send external cells: soft => Uint32Array.t = "cells"
