namespace messageprocessinglogs.TraceMessages;

entity TraceMessages {
  key TraceId            : Integer64 not null;
      MplId              : String not null;
      ModelStepId        : String;
      PayloadSize        : Integer64;
      MimeType           : String;

      @Core.MediaType: 'application/octet-stream'
      blob               : LargeBinary;
      Properties         : Association to many TraceMessageProperties {};
      ExchangeProperties : Association to many TraceMessageExchangeProperties {};
};
