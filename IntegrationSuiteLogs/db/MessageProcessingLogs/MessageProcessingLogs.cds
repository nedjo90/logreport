namespace messageprocessinglogs.MessageProcessingLogs;

entity MessageProcessingLogs {
    key MessageGuid            : String not null;
        CorrelationId          : String;
        ApplicationMessageId   : String;
        PredecessorMessageGuid : String;
        ApplicationMessageType : String;

        @odata.Type: 'Edm.DateTime'
        LogStart               : DateTime;

        @odata.Type: 'Edm.DateTime'
        LogEnd                 : DateTime;
        Sender                 : String;
        Receiver               : String;
        IntegrationFlowName    : String;
        Status                 : String;
        AlternateWebLink       : String;
        IntegrationArtifact    : IntegrationArtifact not null;
        LogLevel               : String;
        CustomStatus           : String;
        TransactionId          : String;
        PreviousComponentName  : String;
        LocalComponentName     : String;
        OriginComponentName    : String;
        CustomHeaderProperties : Association to many MessageProcessingLogCustomHeaderProperties {};
        MessageStoreEntries    : Association to many MessageStoreEntries {};
        ErrorInformation       : Association to MessageProcessingLogErrorInformations {};
        AdapterAttributes      : Association to many MessageProcessingLogAdapterAttributes {};
        Attachments            : Association to many MessageProcessingLogAttachments {};
        Runs                   : Association to many MessageProcessingLogRuns {};
};

type IntegrationArtifact {
    Id   : String;
    Name : String;
    Type : String;
};
