namespace messageprocessinglogs.MessageProcessingLogRunStepProperties;

entity MessageProcessingLogRunStepProperties {
  key RunId      : String not null;
  key ChildCount : Integer not null;
  key Name       : String not null;
      Value      : String;
};
