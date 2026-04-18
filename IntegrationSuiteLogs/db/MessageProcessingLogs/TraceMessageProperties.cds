namespace messageprocessinglogs.TraceMessageProperties;

entity TraceMessageProperties {
  key TraceId : Integer64 not null;
  key Name    : String not null;
      Value   : String;
};
