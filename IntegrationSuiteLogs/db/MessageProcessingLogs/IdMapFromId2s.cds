using {messageprocessinglogs.IdMapToIds.IdMapToIds} from './IdMapToIds';


namespace messageprocessinglogs.IdMapFromId2s;

entity IdMapFromId2s {
  key FromId         : String not null;
      ToId2          : String;
      Mapper         : String;

      @odata.Type: 'Edm.DateTimeOffset'
      ExpirationTime : DateTime;
      ToId           : Association to IdMapToIds {};
};
