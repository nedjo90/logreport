namespace messageprocessinglogs.TraceMessageExchangeProperties;

entity TraceMessageExchangeProperties {
  key TraceId : Integer64 not null;
  key Name    : String not null;
      Value   : String;
};
