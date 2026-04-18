namespace messageprocessinglogs.MessageStoreEntryAttachments;

entity MessageStoreEntryAttachments {
  key Id          : String not null;
      Name        : String;
      ContentType : String;

      @Core.MediaType: 'application/octet-stream'
      blob        : LargeBinary;
      Properties  : Association to many MessageStoreEntryAttachmentProperties {};
};
