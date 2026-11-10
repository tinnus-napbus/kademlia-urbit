/-  *scheme-record, cs=content-scheme
/+  records=scheme-record, *test
|%
++  pointer
  ^-  body
  [%pointer [%test 123] %example /foo/bar 1 `~2100.1.1 [%content 0v42]]
::
++  test-scheme-separated-keys
  ;:  weld
    (expect !>(!=((pointer-key:records [%a 1] %example /foo) (pointer-key:records [%b 1] %example /foo))))
    (expect !>(!=((provider-key:records %a 0v42) (provider-key:records %b 0v42))))
    (expect !>(!=((topic-key:records %a /foo) (topic-key:records %b /foo))))
    (expect !>(!=((pointer-key:records [%a 1] %example /foo) (pointer-key:records [%a 2] %example /foo))))
    (expect !>(!=((pointer-key:records [%a 1] %example /foo) (pointer-key:records [%a 1] %example /bar))))
    (expect !>((lte (met 0 (record-key:records pointer)) 128)))
  ==
::
++  test-all-pointer-fields-are-signed
  =/  original=body  pointer
  ?>  ?=(%pointer -.original)
  =/  digest=@uvI  (message:records original)
  ;:  weld
    (expect !>(!=(digest (message:records original(scheme.publisher.value %other)))))
    (expect !>(!=(digest (message:records original(identifier.publisher.value 124)))))
    (expect !>(!=(digest (message:records original(namespace.value %other)))))
    (expect !>(!=(digest (message:records original(name.value /other)))))
    (expect !>(!=(digest (message:records original(revision.value 2)))))
    (expect !>(!=(digest (message:records original(expires.value ~)))))
    (expect !>(!=(digest (message:records original(target.value [%deleted ~])))))
  ==
::
++  test-proof-fingerprint-and-verification-input
  ;:  weld
    (expect !>(!=((fingerprint:records [pointer 1]) (fingerprint:records [pointer 2]))))
    (expect-eq !>(`verification:cs`[[%test 123] (message:records pointer) 42]) !>((verification:records [pointer 42])))
    (expect !>((body-valid:records pointer)))
    (expect !>((fresh:records ~2099.1.1 pointer)))
    (expect !>(!(fresh:records ~2100.1.1 pointer)))
  ==
::
++  test-provider-directory-is-shared-by-publishers
  =/  first=body  [%provider [%test 1] 0v42 1 ~2100.1.1 [%withdraw ~]]
  =/  other=body  [%provider [%test 2] 0v42 2 ~2101.1.1 [%withdraw ~]]
  ;:  weld
    (expect-eq !>((record-key:records first)) !>((record-key:records other)))
    (expect !>(!=((message:records first) (message:records other))))
    (expect !>((body-valid:records first)))
  ==
::
++  test-topic-ancestors-and-withdrawal
  =/  values=(list body)
    (topic-bodies:records [%test 123] /foo/bar/baz 7 ~2100.1.1 & [%gmi 0v42 3])
  ?>  ?=([* * * ~] values)
  ;:  weld
    (expect !>((levy `(list body)`values body-valid:records)))
    (expect-eq !>((topic-key:records %test /foo/bar/baz)) !>((record-key:records i.values)))
    (expect-eq !>((topic-key:records %test /foo)) !>((record-key:records i.t.values)))
    (expect-eq !>((topic-key:records %test /foo/bar)) !>((record-key:records i.t.t.values)))
    (expect !>(!=((message:records i.values) (message:records i.t.values))))
  ==
::
++  test-invalid-body-context
  ;:  weld
    (expect !>(!(body-valid:records [%pointer [%$ 1] %example /foo 1 ~ [%deleted ~]])))
    (expect !>(!(body-valid:records [%pointer [%test 1] %example ~ 1 ~ [%deleted ~]])))
    (expect !>(!(body-valid:records [%provider [%test 1] (bex 256) 1 ~2100.1.1 [%withdraw ~]])))
    (expect !>(!(body-valid:records [%edge [%test 1] /foo %wrong /foo/bar 1 ~2100.1.1 | [%gmi 0v42 1]])))
  ==
--
