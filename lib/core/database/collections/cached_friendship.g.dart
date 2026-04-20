// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'cached_friendship.dart';

// **************************************************************************
// IsarCollectionGenerator
// **************************************************************************

// coverage:ignore-file
// ignore_for_file: duplicate_ignore, non_constant_identifier_names, constant_identifier_names, invalid_use_of_protected_member, unnecessary_cast, prefer_const_constructors, lines_longer_than_80_chars, require_trailing_commas, inference_failure_on_function_invocation, unnecessary_parenthesis, unnecessary_raw_strings, unnecessary_null_checks, join_return_with_assignment, prefer_final_locals, avoid_js_rounded_ints, avoid_positional_boolean_parameters, always_specify_types

extension GetCachedFriendshipCollection on Isar {
  IsarCollection<CachedFriendship> get cachedFriendships => this.collection();
}

const CachedFriendshipSchema = CollectionSchema(
  name: r'CachedFriendship',
  id: -6494629884638439209,
  properties: {
    r'lastSyncedAt': PropertySchema(
      id: 0,
      name: r'lastSyncedAt',
      type: IsarType.dateTime,
    ),
    r'serverCreatedAt': PropertySchema(
      id: 1,
      name: r'serverCreatedAt',
      type: IsarType.dateTime,
    ),
    r'serverId': PropertySchema(
      id: 2,
      name: r'serverId',
      type: IsarType.long,
    ),
    r'serverUpdatedAt': PropertySchema(
      id: 3,
      name: r'serverUpdatedAt',
      type: IsarType.dateTime,
    ),
    r'status': PropertySchema(
      id: 4,
      name: r'status',
      type: IsarType.byte,
      enumMap: _CachedFriendshipstatusEnumValueMap,
    ),
    r'url': PropertySchema(
      id: 5,
      name: r'url',
      type: IsarType.string,
    ),
    r'userFrom': PropertySchema(
      id: 6,
      name: r'userFrom',
      type: IsarType.string,
    ),
    r'userFromEmail': PropertySchema(
      id: 7,
      name: r'userFromEmail',
      type: IsarType.string,
    ),
    r'userFromName': PropertySchema(
      id: 8,
      name: r'userFromName',
      type: IsarType.string,
    ),
    r'userTo': PropertySchema(
      id: 9,
      name: r'userTo',
      type: IsarType.string,
    ),
    r'userToEmail': PropertySchema(
      id: 10,
      name: r'userToEmail',
      type: IsarType.string,
    ),
    r'userToName': PropertySchema(
      id: 11,
      name: r'userToName',
      type: IsarType.string,
    )
  },
  estimateSize: _cachedFriendshipEstimateSize,
  serialize: _cachedFriendshipSerialize,
  deserialize: _cachedFriendshipDeserialize,
  deserializeProp: _cachedFriendshipDeserializeProp,
  idName: r'id',
  indexes: {
    r'serverId': IndexSchema(
      id: -7950187970872907662,
      name: r'serverId',
      unique: true,
      replace: true,
      properties: [
        IndexPropertySchema(
          name: r'serverId',
          type: IndexType.value,
          caseSensitive: false,
        )
      ],
    )
  },
  links: {},
  embeddedSchemas: {},
  getId: _cachedFriendshipGetId,
  getLinks: _cachedFriendshipGetLinks,
  attach: _cachedFriendshipAttach,
  version: '3.1.0+1',
);

int _cachedFriendshipEstimateSize(
  CachedFriendship object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  {
    final value = object.url;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.userFrom;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.userFromEmail;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.userFromName;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.userTo;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.userToEmail;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  {
    final value = object.userToName;
    if (value != null) {
      bytesCount += 3 + value.length * 3;
    }
  }
  return bytesCount;
}

void _cachedFriendshipSerialize(
  CachedFriendship object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeDateTime(offsets[0], object.lastSyncedAt);
  writer.writeDateTime(offsets[1], object.serverCreatedAt);
  writer.writeLong(offsets[2], object.serverId);
  writer.writeDateTime(offsets[3], object.serverUpdatedAt);
  writer.writeByte(offsets[4], object.status.index);
  writer.writeString(offsets[5], object.url);
  writer.writeString(offsets[6], object.userFrom);
  writer.writeString(offsets[7], object.userFromEmail);
  writer.writeString(offsets[8], object.userFromName);
  writer.writeString(offsets[9], object.userTo);
  writer.writeString(offsets[10], object.userToEmail);
  writer.writeString(offsets[11], object.userToName);
}

CachedFriendship _cachedFriendshipDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  final object = CachedFriendship();
  object.id = id;
  object.lastSyncedAt = reader.readDateTime(offsets[0]);
  object.serverCreatedAt = reader.readDateTimeOrNull(offsets[1]);
  object.serverId = reader.readLongOrNull(offsets[2]);
  object.serverUpdatedAt = reader.readDateTimeOrNull(offsets[3]);
  object.status =
      _CachedFriendshipstatusValueEnumMap[reader.readByteOrNull(offsets[4])] ??
          CachedFriendshipStatus.pending;
  object.url = reader.readStringOrNull(offsets[5]);
  object.userFrom = reader.readStringOrNull(offsets[6]);
  object.userFromEmail = reader.readStringOrNull(offsets[7]);
  object.userFromName = reader.readStringOrNull(offsets[8]);
  object.userTo = reader.readStringOrNull(offsets[9]);
  object.userToEmail = reader.readStringOrNull(offsets[10]);
  object.userToName = reader.readStringOrNull(offsets[11]);
  return object;
}

P _cachedFriendshipDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readDateTime(offset)) as P;
    case 1:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 2:
      return (reader.readLongOrNull(offset)) as P;
    case 3:
      return (reader.readDateTimeOrNull(offset)) as P;
    case 4:
      return (_CachedFriendshipstatusValueEnumMap[
              reader.readByteOrNull(offset)] ??
          CachedFriendshipStatus.pending) as P;
    case 5:
      return (reader.readStringOrNull(offset)) as P;
    case 6:
      return (reader.readStringOrNull(offset)) as P;
    case 7:
      return (reader.readStringOrNull(offset)) as P;
    case 8:
      return (reader.readStringOrNull(offset)) as P;
    case 9:
      return (reader.readStringOrNull(offset)) as P;
    case 10:
      return (reader.readStringOrNull(offset)) as P;
    case 11:
      return (reader.readStringOrNull(offset)) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

const _CachedFriendshipstatusEnumValueMap = {
  'pending': 0,
  'accepted': 1,
  'rejected': 2,
  'blocked': 3,
};
const _CachedFriendshipstatusValueEnumMap = {
  0: CachedFriendshipStatus.pending,
  1: CachedFriendshipStatus.accepted,
  2: CachedFriendshipStatus.rejected,
  3: CachedFriendshipStatus.blocked,
};

Id _cachedFriendshipGetId(CachedFriendship object) {
  return object.id;
}

List<IsarLinkBase<dynamic>> _cachedFriendshipGetLinks(CachedFriendship object) {
  return [];
}

void _cachedFriendshipAttach(
    IsarCollection<dynamic> col, Id id, CachedFriendship object) {
  object.id = id;
}

extension CachedFriendshipByIndex on IsarCollection<CachedFriendship> {
  Future<CachedFriendship?> getByServerId(int? serverId) {
    return getByIndex(r'serverId', [serverId]);
  }

  CachedFriendship? getByServerIdSync(int? serverId) {
    return getByIndexSync(r'serverId', [serverId]);
  }

  Future<bool> deleteByServerId(int? serverId) {
    return deleteByIndex(r'serverId', [serverId]);
  }

  bool deleteByServerIdSync(int? serverId) {
    return deleteByIndexSync(r'serverId', [serverId]);
  }

  Future<List<CachedFriendship?>> getAllByServerId(List<int?> serverIdValues) {
    final values = serverIdValues.map((e) => [e]).toList();
    return getAllByIndex(r'serverId', values);
  }

  List<CachedFriendship?> getAllByServerIdSync(List<int?> serverIdValues) {
    final values = serverIdValues.map((e) => [e]).toList();
    return getAllByIndexSync(r'serverId', values);
  }

  Future<int> deleteAllByServerId(List<int?> serverIdValues) {
    final values = serverIdValues.map((e) => [e]).toList();
    return deleteAllByIndex(r'serverId', values);
  }

  int deleteAllByServerIdSync(List<int?> serverIdValues) {
    final values = serverIdValues.map((e) => [e]).toList();
    return deleteAllByIndexSync(r'serverId', values);
  }

  Future<Id> putByServerId(CachedFriendship object) {
    return putByIndex(r'serverId', object);
  }

  Id putByServerIdSync(CachedFriendship object, {bool saveLinks = true}) {
    return putByIndexSync(r'serverId', object, saveLinks: saveLinks);
  }

  Future<List<Id>> putAllByServerId(List<CachedFriendship> objects) {
    return putAllByIndex(r'serverId', objects);
  }

  List<Id> putAllByServerIdSync(List<CachedFriendship> objects,
      {bool saveLinks = true}) {
    return putAllByIndexSync(r'serverId', objects, saveLinks: saveLinks);
  }
}

extension CachedFriendshipQueryWhereSort
    on QueryBuilder<CachedFriendship, CachedFriendship, QWhere> {
  QueryBuilder<CachedFriendship, CachedFriendship, QAfterWhere> anyId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(const IdWhereClause.any());
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterWhere> anyServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        const IndexWhereClause.any(indexName: r'serverId'),
      );
    });
  }
}

extension CachedFriendshipQueryWhere
    on QueryBuilder<CachedFriendship, CachedFriendship, QWhereClause> {
  QueryBuilder<CachedFriendship, CachedFriendship, QAfterWhereClause> idEqualTo(
      Id id) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: id,
        upper: id,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterWhereClause>
      idNotEqualTo(Id id) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            )
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            );
      } else {
        return query
            .addWhereClause(
              IdWhereClause.greaterThan(lower: id, includeLower: false),
            )
            .addWhereClause(
              IdWhereClause.lessThan(upper: id, includeUpper: false),
            );
      }
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterWhereClause>
      idGreaterThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.greaterThan(lower: id, includeLower: include),
      );
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterWhereClause>
      idLessThan(Id id, {bool include = false}) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(
        IdWhereClause.lessThan(upper: id, includeUpper: include),
      );
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterWhereClause> idBetween(
    Id lowerId,
    Id upperId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IdWhereClause.between(
        lower: lowerId,
        includeLower: includeLower,
        upper: upperId,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterWhereClause>
      serverIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'serverId',
        value: [null],
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterWhereClause>
      serverIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'serverId',
        lower: [null],
        includeLower: false,
        upper: [],
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterWhereClause>
      serverIdEqualTo(int? serverId) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.equalTo(
        indexName: r'serverId',
        value: [serverId],
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterWhereClause>
      serverIdNotEqualTo(int? serverId) {
    return QueryBuilder.apply(this, (query) {
      if (query.whereSort == Sort.asc) {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'serverId',
              lower: [],
              upper: [serverId],
              includeUpper: false,
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'serverId',
              lower: [serverId],
              includeLower: false,
              upper: [],
            ));
      } else {
        return query
            .addWhereClause(IndexWhereClause.between(
              indexName: r'serverId',
              lower: [serverId],
              includeLower: false,
              upper: [],
            ))
            .addWhereClause(IndexWhereClause.between(
              indexName: r'serverId',
              lower: [],
              upper: [serverId],
              includeUpper: false,
            ));
      }
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterWhereClause>
      serverIdGreaterThan(
    int? serverId, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'serverId',
        lower: [serverId],
        includeLower: include,
        upper: [],
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterWhereClause>
      serverIdLessThan(
    int? serverId, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'serverId',
        lower: [],
        upper: [serverId],
        includeUpper: include,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterWhereClause>
      serverIdBetween(
    int? lowerServerId,
    int? upperServerId, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addWhereClause(IndexWhereClause.between(
        indexName: r'serverId',
        lower: [lowerServerId],
        includeLower: includeLower,
        upper: [upperServerId],
        includeUpper: includeUpper,
      ));
    });
  }
}

extension CachedFriendshipQueryFilter
    on QueryBuilder<CachedFriendship, CachedFriendship, QFilterCondition> {
  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      idEqualTo(Id value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      idGreaterThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      idLessThan(
    Id value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'id',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      idBetween(
    Id lower,
    Id upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'id',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      lastSyncedAtEqualTo(DateTime value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'lastSyncedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      lastSyncedAtGreaterThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'lastSyncedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      lastSyncedAtLessThan(
    DateTime value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'lastSyncedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      lastSyncedAtBetween(
    DateTime lower,
    DateTime upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'lastSyncedAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverCreatedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'serverCreatedAt',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverCreatedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'serverCreatedAt',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverCreatedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'serverCreatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverCreatedAtGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'serverCreatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverCreatedAtLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'serverCreatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverCreatedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'serverCreatedAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverIdIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'serverId',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverIdIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'serverId',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverIdEqualTo(int? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'serverId',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverIdGreaterThan(
    int? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'serverId',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverIdLessThan(
    int? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'serverId',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverIdBetween(
    int? lower,
    int? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'serverId',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverUpdatedAtIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'serverUpdatedAt',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverUpdatedAtIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'serverUpdatedAt',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverUpdatedAtEqualTo(DateTime? value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'serverUpdatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverUpdatedAtGreaterThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'serverUpdatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverUpdatedAtLessThan(
    DateTime? value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'serverUpdatedAt',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      serverUpdatedAtBetween(
    DateTime? lower,
    DateTime? upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'serverUpdatedAt',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      statusEqualTo(CachedFriendshipStatus value) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'status',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      statusGreaterThan(
    CachedFriendshipStatus value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'status',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      statusLessThan(
    CachedFriendshipStatus value, {
    bool include = false,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'status',
        value: value,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      statusBetween(
    CachedFriendshipStatus lower,
    CachedFriendshipStatus upper, {
    bool includeLower = true,
    bool includeUpper = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'status',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      urlIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'url',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      urlIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'url',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      urlEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'url',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      urlGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'url',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      urlLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'url',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      urlBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'url',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      urlStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'url',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      urlEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'url',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      urlContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'url',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      urlMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'url',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      urlIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'url',
        value: '',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      urlIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'url',
        value: '',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'userFrom',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'userFrom',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userFrom',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'userFrom',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'userFrom',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'userFrom',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'userFrom',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'userFrom',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'userFrom',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'userFrom',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userFrom',
        value: '',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'userFrom',
        value: '',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromEmailIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'userFromEmail',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromEmailIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'userFromEmail',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromEmailEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userFromEmail',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromEmailGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'userFromEmail',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromEmailLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'userFromEmail',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromEmailBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'userFromEmail',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromEmailStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'userFromEmail',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromEmailEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'userFromEmail',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromEmailContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'userFromEmail',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromEmailMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'userFromEmail',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromEmailIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userFromEmail',
        value: '',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromEmailIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'userFromEmail',
        value: '',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromNameIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'userFromName',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromNameIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'userFromName',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromNameEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userFromName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromNameGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'userFromName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromNameLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'userFromName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromNameBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'userFromName',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromNameStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'userFromName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromNameEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'userFromName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromNameContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'userFromName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromNameMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'userFromName',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromNameIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userFromName',
        value: '',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userFromNameIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'userFromName',
        value: '',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'userTo',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'userTo',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userTo',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'userTo',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'userTo',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'userTo',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'userTo',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'userTo',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'userTo',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'userTo',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userTo',
        value: '',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'userTo',
        value: '',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToEmailIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'userToEmail',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToEmailIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'userToEmail',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToEmailEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userToEmail',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToEmailGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'userToEmail',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToEmailLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'userToEmail',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToEmailBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'userToEmail',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToEmailStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'userToEmail',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToEmailEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'userToEmail',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToEmailContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'userToEmail',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToEmailMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'userToEmail',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToEmailIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userToEmail',
        value: '',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToEmailIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'userToEmail',
        value: '',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToNameIsNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNull(
        property: r'userToName',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToNameIsNotNull() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(const FilterCondition.isNotNull(
        property: r'userToName',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToNameEqualTo(
    String? value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userToName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToNameGreaterThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        include: include,
        property: r'userToName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToNameLessThan(
    String? value, {
    bool include = false,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.lessThan(
        include: include,
        property: r'userToName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToNameBetween(
    String? lower,
    String? upper, {
    bool includeLower = true,
    bool includeUpper = true,
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.between(
        property: r'userToName',
        lower: lower,
        includeLower: includeLower,
        upper: upper,
        includeUpper: includeUpper,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToNameStartsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.startsWith(
        property: r'userToName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToNameEndsWith(
    String value, {
    bool caseSensitive = true,
  }) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.endsWith(
        property: r'userToName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToNameContains(String value, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.contains(
        property: r'userToName',
        value: value,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToNameMatches(String pattern, {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.matches(
        property: r'userToName',
        wildcard: pattern,
        caseSensitive: caseSensitive,
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToNameIsEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.equalTo(
        property: r'userToName',
        value: '',
      ));
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterFilterCondition>
      userToNameIsNotEmpty() {
    return QueryBuilder.apply(this, (query) {
      return query.addFilterCondition(FilterCondition.greaterThan(
        property: r'userToName',
        value: '',
      ));
    });
  }
}

extension CachedFriendshipQueryObject
    on QueryBuilder<CachedFriendship, CachedFriendship, QFilterCondition> {}

extension CachedFriendshipQueryLinks
    on QueryBuilder<CachedFriendship, CachedFriendship, QFilterCondition> {}

extension CachedFriendshipQuerySortBy
    on QueryBuilder<CachedFriendship, CachedFriendship, QSortBy> {
  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByLastSyncedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedAt', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByLastSyncedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedAt', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByServerCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverCreatedAt', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByServerCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverCreatedAt', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByServerUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverUpdatedAt', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByServerUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverUpdatedAt', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByStatus() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByStatusDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy> sortByUrl() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'url', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByUrlDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'url', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByUserFrom() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userFrom', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByUserFromDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userFrom', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByUserFromEmail() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userFromEmail', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByUserFromEmailDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userFromEmail', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByUserFromName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userFromName', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByUserFromNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userFromName', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByUserTo() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userTo', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByUserToDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userTo', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByUserToEmail() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userToEmail', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByUserToEmailDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userToEmail', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByUserToName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userToName', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      sortByUserToNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userToName', Sort.desc);
    });
  }
}

extension CachedFriendshipQuerySortThenBy
    on QueryBuilder<CachedFriendship, CachedFriendship, QSortThenBy> {
  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy> thenById() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'id', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByLastSyncedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedAt', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByLastSyncedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'lastSyncedAt', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByServerCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverCreatedAt', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByServerCreatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverCreatedAt', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByServerIdDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverId', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByServerUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverUpdatedAt', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByServerUpdatedAtDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'serverUpdatedAt', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByStatus() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByStatusDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'status', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy> thenByUrl() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'url', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByUrlDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'url', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByUserFrom() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userFrom', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByUserFromDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userFrom', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByUserFromEmail() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userFromEmail', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByUserFromEmailDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userFromEmail', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByUserFromName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userFromName', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByUserFromNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userFromName', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByUserTo() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userTo', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByUserToDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userTo', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByUserToEmail() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userToEmail', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByUserToEmailDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userToEmail', Sort.desc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByUserToName() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userToName', Sort.asc);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QAfterSortBy>
      thenByUserToNameDesc() {
    return QueryBuilder.apply(this, (query) {
      return query.addSortBy(r'userToName', Sort.desc);
    });
  }
}

extension CachedFriendshipQueryWhereDistinct
    on QueryBuilder<CachedFriendship, CachedFriendship, QDistinct> {
  QueryBuilder<CachedFriendship, CachedFriendship, QDistinct>
      distinctByLastSyncedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'lastSyncedAt');
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QDistinct>
      distinctByServerCreatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'serverCreatedAt');
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QDistinct>
      distinctByServerId() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'serverId');
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QDistinct>
      distinctByServerUpdatedAt() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'serverUpdatedAt');
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QDistinct>
      distinctByStatus() {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'status');
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QDistinct> distinctByUrl(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'url', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QDistinct>
      distinctByUserFrom({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'userFrom', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QDistinct>
      distinctByUserFromEmail({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'userFromEmail',
          caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QDistinct>
      distinctByUserFromName({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'userFromName', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QDistinct> distinctByUserTo(
      {bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'userTo', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QDistinct>
      distinctByUserToEmail({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'userToEmail', caseSensitive: caseSensitive);
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendship, QDistinct>
      distinctByUserToName({bool caseSensitive = true}) {
    return QueryBuilder.apply(this, (query) {
      return query.addDistinctBy(r'userToName', caseSensitive: caseSensitive);
    });
  }
}

extension CachedFriendshipQueryProperty
    on QueryBuilder<CachedFriendship, CachedFriendship, QQueryProperty> {
  QueryBuilder<CachedFriendship, int, QQueryOperations> idProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'id');
    });
  }

  QueryBuilder<CachedFriendship, DateTime, QQueryOperations>
      lastSyncedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'lastSyncedAt');
    });
  }

  QueryBuilder<CachedFriendship, DateTime?, QQueryOperations>
      serverCreatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'serverCreatedAt');
    });
  }

  QueryBuilder<CachedFriendship, int?, QQueryOperations> serverIdProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'serverId');
    });
  }

  QueryBuilder<CachedFriendship, DateTime?, QQueryOperations>
      serverUpdatedAtProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'serverUpdatedAt');
    });
  }

  QueryBuilder<CachedFriendship, CachedFriendshipStatus, QQueryOperations>
      statusProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'status');
    });
  }

  QueryBuilder<CachedFriendship, String?, QQueryOperations> urlProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'url');
    });
  }

  QueryBuilder<CachedFriendship, String?, QQueryOperations> userFromProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'userFrom');
    });
  }

  QueryBuilder<CachedFriendship, String?, QQueryOperations>
      userFromEmailProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'userFromEmail');
    });
  }

  QueryBuilder<CachedFriendship, String?, QQueryOperations>
      userFromNameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'userFromName');
    });
  }

  QueryBuilder<CachedFriendship, String?, QQueryOperations> userToProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'userTo');
    });
  }

  QueryBuilder<CachedFriendship, String?, QQueryOperations>
      userToEmailProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'userToEmail');
    });
  }

  QueryBuilder<CachedFriendship, String?, QQueryOperations>
      userToNameProperty() {
    return QueryBuilder.apply(this, (query) {
      return query.addPropertyName(r'userToName');
    });
  }
}
