/-  *scheme-record, cs=content-scheme
/+  fixture=scheme-test-verifier, records=scheme-record, *test
|%
++  test-signed-record-and-tampered-body
  =/  original=body  [%pointer [%test 42] %example /index 1 ~ [%content 0v123]]
  =/  evidence=@  (sign:fixture (publisher:records original) (message:records original))
  ?>  ?=(%pointer -.original)
  ;:  weld
    (expect-eq !>(%valid) !>((verify:fixture (verification:records [original evidence]))))
    (expect-eq !>(%invalid) !>((verify:fixture (verification:records [original(revision.value 2) evidence]))))
    (expect-eq !>(%invalid) !>((verify:fixture (verification:records [original(scheme.publisher.value %other) evidence]))))
    (expect-eq !>(%invalid) !>((verify:fixture (verification:records [original(identifier.publisher.value 43) evidence]))))
    (expect-eq !>(%invalid) !>((verify:fixture (verification:records [original ~]))))
  ==
--
