using {messageprocessinglogs.IdMapToIds.IdMapToIds} from './IdMapToIds';

namespace messageprocessinglogs.IdMapFromIds;

entity IdMapFromIds {
  key FromId : String not null;
      ToIds  : Association to many IdMapToIds {};
};
