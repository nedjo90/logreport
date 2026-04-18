namespace messageprocessinglogs.MessageStoreEntries;

entity MessageStoreEntries {
  key Id             : String not null;
      MessageGuid    : String;
      MessageStoreId : String;

      @odata.Type    : 'Edm.DateTime'
      TimeStamp      : DateTime;
      HasAttachments : Boolean;

      @Core.MediaType: 'application/octet-stream'
      blob           : LargeBinary;
      Attachments    : Association to many MessageStoreEntryAttachments {};
      Properties     : Association to many MessageStoreEntryProperties {};
};
