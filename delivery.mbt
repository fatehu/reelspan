///|
/// A pass group, e.g. beauty, depth, and both stereo eyes. ready, retry
/// and held partition the grid. Held on any pass blocks a coupled rerender.
#derive(Debug, Eq, ToJson)
pub struct Delivery {
  ready : Selection
  retry : Selection
  held : Selection
  absent_everywhere : Selection
  partial : Selection
}

///|
#derive(Debug, Eq)
pub suberror DeliveryError {
  NoPasses
  RepeatedPass(Int32)
  DifferentPattern
}

///|
/// Combine observations for distinct outputs on an identical grid.
/// Each audit's individual retry selection stays available for per-pass work.
pub fn combine(passes : ArrayView[Audit]) -> Delivery raise {
  guard passes.length() > 0 else { raise NoPasses }
  let seen : Map[Pattern, Bool] = Map([])
  let mut ready = passes[0].good
  let mut present = ready
  let mut absent = passes[0].missing
  let mut held = passes[0].held
  for i, a in passes {
    if seen.contains(a.name) {
      raise RepeatedPass(i)
    }
    seen[a.name] = true
    if i == 0 {
      continue
    }
    ready = ready.intersection(a.good)
    present = present.union(a.good)
    held = held.union(a.held)
    absent = absent.intersection(a.missing)
  }
  {
    ready,
    retry: ready.union(held).complement(),
    held,
    absent_everywhere: absent,
    partial: present.difference(ready),
  }
}

///|
/// Changes between two independent observations of the same pass.
#derive(Debug, Eq, ToJson)
pub struct Changes {
  recovered : Selection
  regressed : Selection
  still_blocked : Selection
}

///|
/// Compare good-frame membership. This does not assume old files survive.
pub fn Audit::since(self : Audit, old : Audit) -> Changes raise {
  guard self.name == old.name else { raise DifferentPattern }
  {
    recovered: self.good.difference(old.good),
    regressed: old.good.difference(self.good),
    still_blocked: self.good.union(old.good).complement(),
  }
}
