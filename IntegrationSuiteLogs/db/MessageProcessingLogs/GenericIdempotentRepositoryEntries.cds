namespace messageprocessinglogs.GenericIdempotentRepositoryEntries;

entity GenericIdempotentRepositoryEntries {
    key HexVendor      : String not null;
    key HexSource      : String not null;
    key HexEntry       : String not null;
    key HexComponent   : String not null;
        Source         : String;
        Entry          : String;
        Component      : String;
        Vendor         : String;
        CreationTime   : Integer64;
        ExpirationTime : Integer64;
};
