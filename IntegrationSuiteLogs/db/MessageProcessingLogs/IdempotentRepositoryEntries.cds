namespace messageprocessinglogs.IdempotentRepositoryEntries;

entity IdempotentRepositoryEntries {
  key HexSource      : String not null;
  key HexEntry       : String not null;
      Source         : String;
      Entry          : String;
      Component      : String;
      CreationTime   : Integer64;
      ExpirationTime : Integer64;
};
