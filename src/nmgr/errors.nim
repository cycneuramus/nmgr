type NmgrError* = object of CatchableError

template fail*(msg: string) =
  raise newException(NmgrError, msg)
