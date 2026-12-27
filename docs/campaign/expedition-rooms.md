# Room contracts | One Wrong Pin 1–20

> **Since 0.33.0 the amber relic and the pins that only moved it are out of the game, by the owner's decision of Dec 27. A star is given for a win, one for a win without a mistake, one for a win without a hint. Where this document speaks of the amber, see the first section of [AGENTS.md](../../AGENTS.md).**

Read [the integrated specification](expeditions.md) first. Use positions for the player and board IDs in code. The following are functional requirements, not a list of the only allowed solutions. In each original rescue example, finish with the original objective. In each full example, assume a clean scored room and a passenger entering 9 and 10. Room 1 and 2 intentionally award the relic with the lesson.

## Shared interaction rules

- Added brass controls are single-use pulls. Use the semantic names below in the reducer, layouts, hint search and [examples](expedition-cases.json). Keep all existing pin IDs. The new control is visible and usable from entry unless a specific rule limits its appearance. A physical miss spends the control and forfeits that bonus, while the miner keeps playing unless a fatal condition applies.
- Account for one accepted pull and, where active, one gear tooth per added action. The first-pull crushers on boards 14, 119 and 120 apply to new controls as well. On 112 the pawl is still required first. Keep the original win and loss precedence except for the explicitly rerouted machinery below. Store outcomes as persistent flags at the moment of action, never infer previous timing from sorted pin IDs.
- Make every opportunity readable. Position controls next to the named load, add a visible socket and a continuous path to its destination. Amber is an objective, blue marks the family path and the four secret compartments carry matching carved symbols. Keep the original large gold ring silhouette. Do not encode safety by color. Match the established scale and art style.
- Pin coordinates belong to the implementation pass. Verify 48 dp targets after all scene transforms and moving attachments. Where a socket is reused, the enabling gesture must be fully released before the new control can receive input. No board may require a timed finger movement or a forced mistake to learn a secret.
- Keep opportunities that have simply expired visible as an empty catch or closed hatch. If a handle is explicitly retired, it cannot consume a pull, a gear tooth or a hint. Test every alternative order that yields the same physical result.

### 01 · First Light · board 101

The miner scoops the amber stone off the threshold automatically. Light the three stars in order, then fold them into the picker. No extra ring and no failure. Teach the pouch without an explanatory modal.

- Original rescue · `gate`
- Three stars · `gate`

### 02 · Steam Steps · board 102

Cooling the channel exposes a stone inside the new path. The miner collects it while crossing. Show the cost of an early gate before contact. A recovered attempt still earns the relic.

- Original rescue · `water gate`
- Three stars · `water gate`

### 03 · Crocodile Cistern · board 13

Add pan beneath the lip of the furnace. Hot lava frees a nugget. Lower the pan after lava and before water to catch it. Too early, the hot first splash bends the empty tray. Too late, the nugget is embedded in the bridge. Neither miss blocks the exit.

- Original rescue · `lava water gate`
- Three stars · `lava pan water gate`

### 04 · Let Sleeping Giants Lie · board 15

Add a small net beneath the side gutter. Stretch it before rocks to catch the amber fragment bounced off the bridge. The whole boulder must keep rolling. A late net hangs empty. The bridge pin still drops the crossing.

- Original rescue · `rocks gate`
- Three stars · `net rocks gate`

### 05 · One Tooth Left · board 14

Add tray below the key chute. The stop must still be the first pull, including new inputs. Lowering the tray after stop and before key separates the amber pendant from the key. The key still reaches the miner. A late tray normally finds nothing. See the engraved latch exception below.

- Original rescue · `stop key gate`
- Three stars · `stop tray key gate`

### 06 · The Last Wagon · board 106

Fit a collapsible bag on the cart. The same catch pin that stops the cart raises the hook for the bag. Pull bag after brake and before ore. Gold dust drops into it as the cart rolls. Before brake it slips off the hook. After ore the cart is gone.

- Original rescue · `brake ore gate`
- Three stars · `brake bag ore gate`

### 07 · Two Lamps · board 17

A short brass chute can direct the cold condensate into a lower wheel. Pull chute after water and before either rider to release the amber stone. An early chute warps in the heat. A late one is blocked by the first landing. Preserve both rider orders and require both survivors.

- Original rescue · `water left right`
- Three stars · `water chute right left`

### 08 · The Raft Comes First · board 108

The sling holds a fox and an amber clasp. Pulling sling while a raft is below and before water puts the fox and clasp on deck. Anchor can come before or after seating. Without a deck the fox returns to the ledge. The surge closes an unused sling. A safe crossing with the fox carries it to 9. A failed crossing lets the fox return safely. See the fox brief for animation.

- Original rescue · `raft anchor water gate`
- Three stars · `raft sling anchor water gate`

### 09 · Dinner Bell · board 109

With the fox, lowering basket after bait but before cage lands it on the far canopy with the amber clasp. The cage visibly retracts the canopy. Early basket sends the fox home, late basket is inactive. Without the passenger, the same basket holds a supply parcel. Deliver it in the same window for treasure and a two-star maximum. Alone with no basket pull the original board remains valid.

- Original rescue · `bait cage gate`
- Three stars · `bait basket cage gate`

### 10 · The Fork · board 110

The upper shelter protects the passenger and awards its stamp. The lower blue tunnel holds the amber stone and leads to the family. A lower win alone grants the relic and at most two stars. See the water distributor below for the third route and the upper treasure variant.

- Original rescue · `cart rocks gate`
- Three stars · `switch shield water gate`

### 11 · Stand on the Mark · board 111

The open backpack must be under the chute. Pull pocket to unfold an amber mesh after the miner boards but before the key falls. Otherwise the key still works and the amber flakes slip through. Show the material and a cast shadow in the shaft.

- Original rescue · `dock gate key latch`
- Three stars · `dock gate pocket key latch`

### 12 · Equal Weight · board 112

A small scoop tips gold dust from the balanced fulcrum. It works only while the pointer has returned to center with sand and one rider on the pans. Dust has negligible mass. Pulling scoop before catch moves the scale without its pawl and loses. Wrong timing after catch spills the dust. Both first riders remain valid.

- Original rescue · `catch left sand right bell`
- Three stars · `catch right sand scoop left bell`

### 13 · Three Teeth · board 113

Mount a pouch under the deployed blast guard before lighting the fuse. It catches the amber crystal as the trolley docks. An early pouch folds underneath the guard. Every accepted pull after ignition, including pouch, spends a tooth before any other result. No cost for a preview.

- Original rescue · `key guard fuse trolley gate`
- Three stars · `guard key pouch fuse trolley gate`

### 14 · The Moving Target · board 114

Add a mesh to the cable platform. Pull sieve after the bucket has been lowered and filled but before gate. It catches the floating amber when tip cools the ramp. Keep water-first valid. Add the separate optional spillway route described below.

- Original rescue · `bucket water gate tip`
- Three stars · `bucket water sieve gate tip`

### 15 · The Bell and the Beast · board 115

Hang a basket on the padded cart to catch the loose gem. The two supports are the parked cart and the closed cage. Pull basket after both are ready and before rocks. A premature basket has no support. A late basket misses the stone. Preserve every original interleaving and the single-cart diversion below.

- Original rescue · `bait cage cart rocks gate`
- Three stars · `cart bait cage basket rocks gate`

### 16 · The Mixing Vault · board 16

Use the existing inward priority rules. Add skim above the bowl. The amber floats only while the closed bowl holds water and no lava. Skim then, and it drops into the pocket. If both substances are already present it is sealed inside the slab. A dry skim misses. The hero still needs the far gate open.

- Original rescue · `water water_in lava lava_in basin chest hero`
- Three stars · `water_in water skim lava_in lava basin chest hero`

### 17 · The Return Trip · board 117

A drifting pouch passes the empty ferry at the island. Lower hook after the first rider disembarks and before return, then carry the bag home with the second rider. A premature or late hook catches nothing. Both original riders remain mandatory.

- Original rescue · `anchor raft water left return right dock`
- Three stars · `anchor raft water left hook return right dock`

### 18 · Choose Your Crew · board 118

The north helper takes the short key route, leaving the amber locked in the ore cart. The south helper delivers the cart and its amber. The shared bell still needs one helper aboard. Add the optional north rope route below so a careful climber can bring the amber too.

- Original rescue · `north key bell exit`
- Three stars · `south catch cart rocks bell exit`

### 19 · The Flood Clock · board 119

A sealed locker needs the raft as a base and the chain as its anchor. Attach locker after both and before ignition so that it collects the relic when the water rises. Missing either support tips it into the dock. Stop must be first. Every accepted post-ignition pull spends one of five teeth, including locker.

- Original rescue · `stop raft chain fuse flood gate key lift`
- Three stars · `stop chain raft locker fuse flood gate key lift`

### 20 · The Last Crossing · board 120

The waiting scout can take a parcel from the key chute once the key is in the pack. Pull parcel after key and before partner. The second plate closes the chute. A premature parcel falls into a side drain. Stop must be first. The original two preparation jobs still commute. Keep handles clear by revealing the parcel socket when the stop drops. See the secret cargo path below.

- Original rescue · `stop bait cage lava water scout key partner winch`
- Three stars · `stop bait cage lava water scout key parcel partner winch`

## Branches that change the solution

The following rules add actual destinations for one-use resources. They belong in the reducer. A charged source has exactly one owner after discharge. Show a connected pipe, mechanical selector or shared cable before the player commits. A route-specific step cannot silently spend a second charge. Disable and visibly retract newly irrelevant handles. Retain legacy pin behavior on every path that has used only original controls.

### 5 • The hollow tooth • diamond

After the stop catches, a loose rivet marked with a tiny tuning fork appears on the press. If key falls before tray, a brief shimmer on the lock exposes a new ring named `echo`. It stays until tray or gate, with no time pressure. Pull echo to shake a second amber pendant loose, then tray to catch it. Gate completes the rescue, treasure and first diamond. Pulling tray after key with no echo catches nothing and closes the exception. Gate without catching the pendant is still a normal escape. Hint at the mechanism through a vibrating rivet and a hollow tooth in the wall relief.

### 10 • Three uses for one tank • diamond

Add two linked latches, `wash` and `mill`, beside the water outlet. They are mutually exclusive, one-shot, and only present while the tank is full, the switch is up and the shield is stowed. Lowering shield or switch first reserves ordinary flow. Opening either new latch folds away the other latch, switch and shield. Move the visible pipe with the selector. `water` still controls the one discharge. Do not globally change water-first behavior.

| Tank destination | Required events and consequence |
| --- | --- |
| Ordinary chute | Existing rules. Shield before water cools the lower path. Switch before gate selects it. Upper walk still needs cart before rocks. Unshielded normal water still causes steam |
| Wash sluice | Select wash before water. The upper rail remains selected. Water is safe here and washes amber loose only if cart is parked and rocks have not landed. Then rocks clear the troll. Reversing wash discharge and cart loses the relic but leaves the upper rescue possible. Upper exit is shelter only |
| Hidden wheel | Select mill before water. A water wheel raises a narrow central bridge. Gate before the wheel turns commits the walk into a gap. After water the bridge reaches the family alcove, amber and diamond. The family reward still requires a passenger. The common plank must remain intact. No cart or rocks required |

The old plank catastrophe and uncaught rock still apply. The wheel intake hides behind a cracked rosette with three matching blue tiles. Make it discoverable by sight. The original upper route remains the simplest ordinary rescue and the ordinary lower route remains the advertised reunion path. Do not charge a star for using a longer route.

### 14 • Use the last water to float a path

A new `weir` ring tips the outlet toward a timber trough, available until water is released or drain is opened. The trough and hanging bucket are mutually exclusive destinations. Pulling weir locks the bucket trolley off the path and retires bucket and tip. An already lowered empty bucket is parked out of the way. Water now raises a floating side bridge, leaving the hot ramp untouched. Gate after water wins immediately through the new exit. Gate too soon loses to the dry gap. Drain before water still wastes the supply. Hook still supports the shared safety cable. A sieve set after weir but before water catches the amber at the trough mouth. A previously spent sieve cannot be reset. Show the wheel raising the wood independently of the hot ramp. The ordinary bucket route and its opposite timing for sieve remain legitimate.

### 15 • One cart, two jobs • diamond

Before cart, bait or rocks, a `shunt` pin can send the only cart down the side track instead of under the rock. The brass rail has a concealed bell engraved on its end. With shunt selected, bait must first draw the crocodile into the recess. Sending cart before bait lets the animal smash through the empty trap. Sending cart after bait but before cage wedges the pen shut, strikes the giant bell and drives away the troll. This one collision also knocks an amber gem and diamond from the bell. The cage pin and basket retract on impact. Gate then wins. The untouched boulder support matters. Releasing rocks on this route loses the unprotected walkway at any point.

Closing cage manually after bait but before the shunted cart blocks its spur. The cart now stops short, leaving the troll on the road. Trigger an immediate visible failure when that cart hits the closed barrier. Gate without the successful collision also fails. The shared bridge pin always matters. Without shunt keep every original path. Preserve the deliberate choice between the padded upper catch and the lower bell.

### 18 • One helper and one rope

North and south remain exclusive. After north, expose a narrow `rope` ring on the key perch until key falls. The climber can use the rope to hook the amber, but it swings the key toward the far wall. Lower catch before key to receive it. Without catch, the redirected key falls down the shaft and the lift jams. Catch may be prepared early. Once the key is secured, bell then exit remains mandatory. South retains its original ore path. The two routes now offer different ways to collect the relic.

### 20 • The scout’s counterweight • diamond

One cable can retrieve the amber parcel or a hidden lower locker. After the scout arrives and before key, a brief glint exposes the ring `haul`. It stays available until key. Haul redirects the cable, retires parcel and raises the hidden locker into the key chute. The scout must catch the key next in the normal way. The partner’s weight then lifts the locker into the second seat’s side pocket. On winch with both explorers, deliver the amber and the diamond. The original partner-before-key loss remains. Show the cable sliding under the locker, so the extra reward has a visible cause. Do not cover the existing 11 contacts. Dock mutually exclusive controls in the empty slot left by the scout or stop and reject any stale touch from the previous occupant.

## Failure and hint vocabulary

| Situation | Show before the pull | Afterward |
| --- | --- | --- |
| Failed optional timing | Physical tray, sleeve, moving load or catch point | Show the gem passing the empty collector. Keep the main exit active |
| Passenger route lost | Paw prints and the connected canopy rope | Fox walks to the lit burrow. The miner may continue |
| Tank already spent | Empty tank, selector visibly routed to its destination | Do not offer another fill or charge |
| Secret latch inactive | A closed stone or retracted handle | Ignore old touch IDs and avoid hinting at the latch |
| Gear expired | Remaining teeth, one glowing detent per paid turn | Existing explosion takes precedence over treasure, revival or win |
| Unavailable better objective | Visible resting place of the missed object | Name the remaining reachable goal when the player asks for help |

The first hint identifies the physical dependency without naming the recommended pin. For example in 9, “What holds up the landing?” In 10, “The water can only turn one wheel.” In 13, “Count what is still left after ignition.” In 18, “Where will the key swing?” Keep examples short enough for the smallest phone.
