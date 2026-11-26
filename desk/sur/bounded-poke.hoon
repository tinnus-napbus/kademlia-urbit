::  Persistent state for bounding remote Gall pokes per peer.
::
|%
+$  delivery-id  @ud
+$  delivery-context
  $%  [%request id=@uv]
      [%scheme-request id=@uv]
      [%response id=@uv]
  ==
+$  queued-delivery
  $:  id=delivery-id
      peer=@p
      deadline=@da
      context=delivery-context
      note=note:agent:gall
  ==
+$  active-delivery
  [id=delivery-id context=delivery-context]
+$  peer-delivery
  $:  active=(unit active-delivery)
      responses=(list queued-delivery)
      requests=(list queued-delivery)
      wake=(unit @da)
      rift=(unit @ud)
  ==
+$  delivery-state
  $:  next-id=delivery-id
      peers=(map @p peer-delivery)
      expired-total=@ud
      overflow-dropped=@ud
      limits=$~([16.777.216 134.217.728] [per-peer=@ud total=@ud])
      response-bytes=@ud
      response-peer-bytes=(map @p @ud)
      response-charges=(map delivery-id [peer=@p bytes=@ud])
      byte-dropped=@ud
  ==
+$  delivery-summary
  $:  peers=@ud
      active=@ud
      queued-responses=@ud
      queued-requests=@ud
      expired=@ud
      overflow-dropped=@ud
      response-bytes=@ud
      byte-dropped=@ud
  ==
+$  delivery-ack
  [context=delivery-context error=(unit tang)]
+$  delivery-update
  $:  cards=(list card:agent:gall)
      expired=(list delivery-context)
      acked=(unit delivery-ack)
      state=delivery-state
  ==
--
