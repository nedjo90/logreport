namespace messageprocessinglogs.MessageStoreEntryProperties;

entity MessageStoreEntryProperties {
  key MessageId : String not null;
  key Name      : String not null;
      Value     : String;
};
