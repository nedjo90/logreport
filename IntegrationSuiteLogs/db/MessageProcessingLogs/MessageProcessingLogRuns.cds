namespace messageprocessinglogs.MessageProcessingLogRuns;

entity MessageProcessingLogRuns {
  key Id           : String not null;

      @odata.Type: 'Edm.DateTime'
      RunStart     : DateTime;

      @odata.Type: 'Edm.DateTime'
      RunStop      : DateTime;
      LogLevel     : String;
      OverallState : String;
      ProcessId    : String;
      RunSteps     : Association to many MessageProcessingLogRunSteps {};
};
