namespace messageprocessinglogs.MessageProcessingLogErrorInformations;

entity MessageProcessingLogErrorInformations {
  key MessageGuid          : String not null;
      Type                 : String;
      LastErrorModelStepId : String;

      @Core.MediaType: 'application/octet-stream'
      blob                 : LargeBinary;
};
