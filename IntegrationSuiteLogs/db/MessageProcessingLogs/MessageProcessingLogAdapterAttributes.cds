using {messageprocessinglogs.MessageProcessingLogs.MessageProcessingLogs} from './MessageProcessingLogs';


namespace messageprocessinglogs.MessageProcessingLogAdapterAttributes;

entity MessageProcessingLogAdapterAttributes {
  key Id                   : String not null;
      AdapterId            : String;
      AdapterMessageId     : String;
      Name                 : String;
      Value                : String;
      MessageProcessingLog : Association to MessageProcessingLogs {};
};
