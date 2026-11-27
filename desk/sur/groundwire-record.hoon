/-  cr=content-routing, sc=scheme-coordinator, ic=peer-introduction-coordinator
|%
+$  evidence
  [%groundwire-1 signature=record-signature:cr bundle=(unit @)]
+$  state
  $:  %0
      introductions=state:ic
      pending=(map @uv verifier-request:sc)
      next=@uv
  ==
+$  state-v1  [%1 state=state]
+$  versioned-state
  $%  state-v1
  ==
--
