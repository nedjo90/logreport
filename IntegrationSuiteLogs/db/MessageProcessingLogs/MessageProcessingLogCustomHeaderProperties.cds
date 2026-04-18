namespace messageprocessinglogs.MessageProcessingLogCustomHeaderProperties;

entity MessageProcessingLogCustomHeaderProperties {
  key Id    : String not null;
      Name  : String;
      Value : String;
      Log   : Association to MessageProcessingLogs {};
};
