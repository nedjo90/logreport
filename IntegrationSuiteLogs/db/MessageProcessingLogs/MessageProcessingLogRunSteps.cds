namespace messageprocessinglogs.MessageProcessingLogRunSteps;

entity MessageProcessingLogRunSteps {
  key RunId             : String not null;
  key ChildCount        : Integer not null;

      @odata.Type: 'Edm.DateTime'
      StepStart         : DateTime;

      @odata.Type: 'Edm.DateTime'
      StepStop          : DateTime;
      StepId            : String;
      ModelStepId       : String;
      BranchId          : String;
      Status            : String;
      Error             : String;
      Activity          : String;
      RunStepProperties : Association to many MessageProcessingLogRunStepProperties {};
      TraceMessages     : Association to many TraceMessages {};
};
