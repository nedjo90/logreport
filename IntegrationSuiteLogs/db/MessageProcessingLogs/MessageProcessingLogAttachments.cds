namespace messageprocessinglogs.MessageProcessingLogAttachments;

entity MessageProcessingLogAttachments {
  key Id          : String not null;
      MessageGuid : String;

      @odata.Type    : 'Edm.DateTime'
      TimeStamp   : DateTime;
      Name        : String;
      ContentType : String;
      PayloadSize : Integer64;

      @Core.MediaType: 'application/octet-stream'
      blob        : LargeBinary;
};
