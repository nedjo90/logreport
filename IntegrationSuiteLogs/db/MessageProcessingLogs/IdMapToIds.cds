using {messageprocessinglogs.IdMapFromId2s.IdMapFromId2s} from './IdMapFromId2s';
using {messageprocessinglogs.IdMapFromIds.IdMapFromIds} from './IdMapFromIds';


namespace messageprocessinglogs.IdMapToIds;

entity IdMapToIds {
  key ToId           : String not null;
      FromId_        : String;
      Mapper         : String;

      @odata.Type: 'Edm.DateTimeOffset'
      ExpirationTime : DateTime;
      FromId         : Association to IdMapFromIds {};
      FromId2s       : Association to many IdMapFromId2s {};
};
