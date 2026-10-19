::  exclusive name/topic reservations shared by all clients on a ship.
::  generations fence local intents; they are not signed network revisions.
/-  *publication-ownership
|_  state=ownership-state
::
++  control
  |=  command=ownership-command
  ^-  ownership-result
  ?>  !=(%$ app.owner.intent.command)
  ?>  (gth publication.owner.intent.command 0)
  ?>  (lte (met 0 publication.owner.intent.command) 64)
  ?>  (gth generation.intent.command 0)
  ?-  -.action.command
    %reserve  (reserve intent.command slots.action.command)
    %release  [~ (release intent.command slot.action.command)]
  ==
::
++  notice
  |=  [our=@p command=ownership-command error=(unit ownership-error)]
  ^-  card:agent:gall
  :*  %pass  /ownership/(scot %uv publication.owner.intent.command)/(scot %ud generation.intent.command)
      %agent  [our app.owner.intent.command]
      %poke  %publication-ownership-1
      !>(`ownership-notice`[reply-path.command intent.command error])
  ==
::
::  retain the generation even on conflict so delayed older intents stay stale.
++  reserve
  |=  [intent=publication-intent wanted=(set ownership-slot)]
  ^-  ownership-result
  ?:  (lth generation.intent (~(gut by epochs.state) [owner.intent 0]))
    [`%superseded state]
  =/  advanced=?
    (gth generation.intent (~(gut by epochs.state) [owner.intent 0]))
  =.  epochs.state
    (~(put by epochs.state) owner.intent generation.intent)
  =?  state  advanced  prune
  =/  failure=(unit ownership-error)  (check intent wanted)
  ?^  failure  [failure state]
  :-  ~
  %=  state
    slots
      =/  remaining=(set ownership-slot)  wanted
      =/  out=(map ownership-slot publication-intent)  slots.state
      |-
      ?~  remaining  out
      =/  left=(map ownership-slot publication-intent)
        $(remaining l.remaining)
      $(remaining r.remaining, out (~(put by left) n.remaining intent))
  ==
::
++  check
  |=  [intent=publication-intent wanted=(set ownership-slot)]
  ^-  (unit ownership-error)
  ?~  wanted  ~
  =/  retired=(unit @ud)
    (~(get by released.state) [n.wanted owner.intent])
  ?:  ?&  ?=(^ retired)
          (lte generation.intent u.retired)
      ==
    `%superseded
  =/  held=(unit publication-intent)  (~(get by slots.state) n.wanted)
  ?:  ?&  ?=(^ held)
          !=(owner.intent owner.u.held)
      ==
    `%conflict
  =/  left=(unit ownership-error)  $(wanted l.wanted)
  ?^  left  left
  $(wanted r.wanted)
::
++  current
  |=  intent=publication-intent
  ^-  ?
  =/  epoch=(unit @ud)  (~(get by epochs.state) owner.intent)
  ?~  epoch  |
  =(generation.intent u.epoch)
::
++  owns
  |=  [intent=publication-intent slot=ownership-slot]
  ^-  ?
  ?&  (current intent)
      =(`intent (~(get by slots.state) slot))
  ==
::
::  release only the reservation version the caller actually acquired.
::  an old release cannot remove a newer reservation, even for the same owner.
++  release
  |=  [intent=publication-intent slot=ownership-slot]
  ^-  ownership-state
  =/  advanced=?
    (gth generation.intent (~(gut by epochs.state) [owner.intent 0]))
  =.  epochs.state
    (~(put by epochs.state) owner.intent (max generation.intent (~(gut by epochs.state) [owner.intent 0])))
  =?  state  advanced  prune
  ::  older releases can still remove their exact slot, but need no new fence.
  =?  released.state  (current intent)
    (~(put by released.state) [slot owner.intent] (max generation.intent (~(gut by released.state) [[slot owner.intent] 0])))
  ?.  =(`intent (~(get by slots.state) slot))  state
  state(slots (~(del by slots.state) slot))
::
::  an owner's newer epoch already rejects every older reservation.
++  prune
  %=  state
    released
      %-  ~(rep by released.state)
      |=  $:  [key=[slot=ownership-slot owner=publication-owner] generation=@ud]
              out=(map [ownership-slot publication-owner] @ud)
          ==
      ?:  (lth generation (~(gut by epochs.state) [owner.key 0]))  out
      (~(put by out) key generation)
  ==
--
