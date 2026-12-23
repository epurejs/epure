// The engine of a game, for `pad.plays(game, ~engine=EpurePhysics.Engine.loads)`.
// Rapier comes behind a dynamic import: an app fetches it at its first game,
// and an app that never names this module never bundles it.

/** Loads Rapier once, and makes a world, warmed up. */
let loads = async (): World.t => {
  let ready = await import(RapierWorld.ready)
  await ready()
}
