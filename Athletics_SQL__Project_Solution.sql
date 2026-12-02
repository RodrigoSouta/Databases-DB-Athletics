/*==============================================================*/
/* DBMS name:      Microsoft SQL Server 2008                    */
/* Created on:     10/27/2026 9:29:53 AM                        */
/*==============================================================*/


if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('ATHLETES') and o.name = 'FK_ATHLETES_IS_A_TYPE_PERSONS')
alter table ATHLETES
   drop constraint FK_ATHLETES_IS_A_TYPE_PERSONS
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('ATHLETES_DISCIPLINES_REGISTRATION') and o.name = 'FK_ATHLETES_REGISTRATION')
alter table ATHLETES_DISCIPLINES_REGISTRATION
   drop constraint FK_ATHLETES_REGISTRATION
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('ATHLETES_DISCIPLINES_REGISTRATION') and o.name = 'FK_REGISTRATIONS_DISCIPLINES_CATEGORIES')
alter table ATHLETES_DISCIPLINES_REGISTRATION
   drop constraint FK_REGISTRATIONS_DISCIPLINES_CATEGORIES
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('ATHLETES_DISCIPLINES_REGISTRATION') and o.name = 'FK_REGISTRATION_EDITIONS')
alter table ATHLETES_DISCIPLINES_REGISTRATION
   drop constraint FK_REGISTRATION_EDITIONS
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('CITIES') and o.name = 'FK_CITIES_CONTRIES')
alter table CITIES
   drop constraint FK_CITIES_CONTRIES
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('COACHES') and o.name = 'FK_COACHES_IS_A_TYPE_PERSONS')
alter table COACHES
   drop constraint FK_COACHES_IS_A_TYPE_PERSONS
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('DISCIPLINE_CATEGORIES') and o.name = 'FK_DISCIPLINES_CATEGORIES')
alter table DISCIPLINE_CATEGORIES
   drop constraint FK_DISCIPLINES_CATEGORIES
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('DISCIPLINE_CATEGORIES') and o.name = 'FK_DISCIPLINES_IS_DIVIDE')
alter table DISCIPLINE_CATEGORIES
   drop constraint FK_DISCIPLINES_IS_DIVIDE
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('EDITIONS') and o.name = 'FK_EDITIONS_STADIUMS')
alter table EDITIONS
   drop constraint FK_EDITIONS_STADIUMS
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('EDITIONS') and o.name = 'FK_EDITIONS_COMPETITIONS')
alter table EDITIONS
   drop constraint FK_EDITIONS_COMPETITIONS
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('EVENTS') and o.name = 'FK_EVENTS_EDITIONS')
alter table EVENTS
   drop constraint FK_EVENTS_EDITIONS
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('EVENTS') and o.name = 'FK_EVENTS_IS_ABOUT_DISCIPLI')
alter table EVENTS
   drop constraint FK_EVENTS_IS_ABOUT_DISCIPLI
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('EVENT__PARTICIPANTS') and o.name = 'FK_EVENT_PARTICIPANTS')
alter table EVENT__PARTICIPANTS
   drop constraint FK_EVENT_PARTICIPANTS
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('EVENT__PARTICIPANTS') and o.name = 'FK_EVENT__REGISTRATION')
alter table EVENT__PARTICIPANTS
   drop constraint FK_EVENT__REGISTRATION
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('PERSONS') and o.name = 'FK_PERSONS_NATIONALITY')
alter table PERSONS
   drop constraint FK_PERSONS_NATIONALITY
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('STADIUMS') and o.name = 'FK_STADIUMS_CITY')
alter table STADIUMS
   drop constraint FK_STADIUMS_CITY
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('TRAINED_BY') and o.name = 'FK_ATHLETE_COACH')
alter table TRAINED_BY
   drop constraint FK_ATHLETE_COACH
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('TRAINED_BY') and o.name = 'FK_COACH_ATLHETE')
alter table TRAINED_BY
   drop constraint FK_COACH_ATLHETE
go

if exists (select 1
   from sys.sysreferences r join sys.sysobjects o on (o.id = r.constid and o.type = 'F')
   where r.fkeyid = object_id('WORLD_RECORDS') and o.name = 'FK_WORLD_RECORD_EVENTS')
alter table WORLD_RECORDS
   drop constraint FK_WORLD_RECORD_EVENTS
go

if exists (select 1
            from  sysobjects
           where  id = object_id('ATHLETES')
            and   type = 'U')
   drop table ATHLETES
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('ATHLETES_DISCIPLINES_REGISTRATION')
            and   name  = 'REGISTRATION_DISCIPLINE_FK'
            and   indid > 0
            and   indid < 255)
   drop index ATHLETES_DISCIPLINES_REGISTRATION.REGISTRATION_DISCIPLINE_FK
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('ATHLETES_DISCIPLINES_REGISTRATION')
            and   name  = 'REGISTRATION_EDITION_FK'
            and   indid > 0
            and   indid < 255)
   drop index ATHLETES_DISCIPLINES_REGISTRATION.REGISTRATION_EDITION_FK
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('ATHLETES_DISCIPLINES_REGISTRATION')
            and   name  = 'REGISTRATION_ATHLETE_FK'
            and   indid > 0
            and   indid < 255)
   drop index ATHLETES_DISCIPLINES_REGISTRATION.REGISTRATION_ATHLETE_FK
go

if exists (select 1
            from  sysobjects
           where  id = object_id('ATHLETES_DISCIPLINES_REGISTRATION')
            and   type = 'U')
   drop table ATHLETES_DISCIPLINES_REGISTRATION
go

if exists (select 1
            from  sysobjects
           where  id = object_id('CATEGORIES')
            and   type = 'U')
   drop table CATEGORIES
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('CITIES')
            and   name  = 'CITY_OF_FK'
            and   indid > 0
            and   indid < 255)
   drop index CITIES.CITY_OF_FK
go

if exists (select 1
            from  sysobjects
           where  id = object_id('CITIES')
            and   type = 'U')
   drop table CITIES
go

if exists (select 1
            from  sysobjects
           where  id = object_id('COACHES')
            and   type = 'U')
   drop table COACHES
go

if exists (select 1
            from  sysobjects
           where  id = object_id('COMPETITIONS')
            and   type = 'U')
   drop table COMPETITIONS
go

if exists (select 1
            from  sysobjects
           where  id = object_id('COUNTRIES')
            and   type = 'U')
   drop table COUNTRIES
go

if exists (select 1
            from  sysobjects
           where  id = object_id('DISCIPLINES')
            and   type = 'U')
   drop table DISCIPLINES
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('DISCIPLINE_CATEGORIES')
            and   name  = 'IS_DIVIDED_IN_FK'
            and   indid > 0
            and   indid < 255)
   drop index DISCIPLINE_CATEGORIES.IS_DIVIDED_IN_FK
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('DISCIPLINE_CATEGORIES')
            and   name  = 'IS_CATEGORIZE_FK'
            and   indid > 0
            and   indid < 255)
   drop index DISCIPLINE_CATEGORIES.IS_CATEGORIZE_FK
go

if exists (select 1
            from  sysobjects
           where  id = object_id('DISCIPLINE_CATEGORIES')
            and   type = 'U')
   drop table DISCIPLINE_CATEGORIES
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('EDITIONS')
            and   name  = 'HOSTED_AT_FK'
            and   indid > 0
            and   indid < 255)
   drop index EDITIONS.HOSTED_AT_FK
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('EDITIONS')
            and   name  = 'IS_DIVIDED_INTO_FK'
            and   indid > 0
            and   indid < 255)
   drop index EDITIONS.IS_DIVIDED_INTO_FK
go

if exists (select 1
            from  sysobjects
           where  id = object_id('EDITIONS')
            and   type = 'U')
   drop table EDITIONS
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('EVENTS')
            and   name  = 'IS_ABOUT_FK'
            and   indid > 0
            and   indid < 255)
   drop index EVENTS.IS_ABOUT_FK
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('EVENTS')
            and   name  = 'CONSIST_OF_FK'
            and   indid > 0
            and   indid < 255)
   drop index EVENTS.CONSIST_OF_FK
go

if exists (select 1
            from  sysobjects
           where  id = object_id('EVENTS')
            and   type = 'U')
   drop table EVENTS
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('EVENT__PARTICIPANTS')
            and   name  = 'REGISTRATION_EVENTS_FK'
            and   indid > 0
            and   indid < 255)
   drop index EVENT__PARTICIPANTS.REGISTRATION_EVENTS_FK
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('EVENT__PARTICIPANTS')
            and   name  = 'EVENT_ATHLETES_FK'
            and   indid > 0
            and   indid < 255)
   drop index EVENT__PARTICIPANTS.EVENT_ATHLETES_FK
go

if exists (select 1
            from  sysobjects
           where  id = object_id('EVENT__PARTICIPANTS')
            and   type = 'U')
   drop table EVENT__PARTICIPANTS
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('PERSONS')
            and   name  = 'NATIONALITY_FK'
            and   indid > 0
            and   indid < 255)
   drop index PERSONS.NATIONALITY_FK
go

if exists (select 1
            from  sysobjects
           where  id = object_id('PERSONS')
            and   type = 'U')
   drop table PERSONS
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('STADIUMS')
            and   name  = 'CITY_STADIUMS_FK'
            and   indid > 0
            and   indid < 255)
   drop index STADIUMS.CITY_STADIUMS_FK
go

if exists (select 1
            from  sysobjects
           where  id = object_id('STADIUMS')
            and   type = 'U')
   drop table STADIUMS
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('TRAINED_BY')
            and   name  = 'ATHLETE_OF_COACH_FK'
            and   indid > 0
            and   indid < 255)
   drop index TRAINED_BY.ATHLETE_OF_COACH_FK
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('TRAINED_BY')
            and   name  = 'COACH_OF_ATHLETE_FK'
            and   indid > 0
            and   indid < 255)
   drop index TRAINED_BY.COACH_OF_ATHLETE_FK
go

if exists (select 1
            from  sysobjects
           where  id = object_id('TRAINED_BY')
            and   type = 'U')
   drop table TRAINED_BY
go

if exists (select 1
            from  sysindexes
           where  id    = object_id('WORLD_RECORDS')
            and   name  = 'SETS_RECORD_FK'
            and   indid > 0
            and   indid < 255)
   drop index WORLD_RECORDS.SETS_RECORD_FK
go

if exists (select 1
            from  sysobjects
           where  id = object_id('WORLD_RECORDS')
            and   type = 'U')
   drop table WORLD_RECORDS
go

/*==============================================================*/
/* Table: ATHLETES                                              */
/*==============================================================*/
create table ATHLETES (
   PERSONID             numeric              not null,
   WEIGHT__KG_          float                not null,
   HEIGHT__CM_          float                not null,
   SEX                  varchar(10)          not null
      constraint CKC_SEX_ATHLETES check (SEX in ('Men','Woman')),
   constraint PK_ATHLETES primary key (PERSONID)
)
go

/*==============================================================*/
/* Table: ATHLETES_DISCIPLINES_REGISTRATION                     */
/*==============================================================*/
create table ATHLETES_DISCIPLINES_REGISTRATION (
   REGISTRATIONID       numeric              identity,
   EDITIONID            numeric              not null,
   ATHLETEID            numeric              not null,
   CATEGORYID           numeric              not null,
   DISCIPLINESID        numeric              not null,
   constraint PK_ATHLETES_DISCIPLINES_REGIST primary key nonclustered (REGISTRATIONID)
)
go

/*==============================================================*/
/* Index: REGISTRATION_ATHLETE_FK                               */
/*==============================================================*/
create index REGISTRATION_ATHLETE_FK on ATHLETES_DISCIPLINES_REGISTRATION (
ATHLETEID ASC
)
go

/*==============================================================*/
/* Index: REGISTRATION_EDITION_FK                               */
/*==============================================================*/
create index REGISTRATION_EDITION_FK on ATHLETES_DISCIPLINES_REGISTRATION (
EDITIONID ASC
)
go

/*==============================================================*/
/* Index: REGISTRATION_DISCIPLINE_FK                            */
/*==============================================================*/
create index REGISTRATION_DISCIPLINE_FK on ATHLETES_DISCIPLINES_REGISTRATION (
CATEGORYID ASC,
DISCIPLINESID ASC
)
go

/*==============================================================*/
/* Table: CATEGORIES                                            */
/*==============================================================*/
create table CATEGORIES (
   CATEGORYID           numeric              identity,
   AGEGROUP             varchar(20)          null,
   SEX                  varchar(10)          not null
      constraint CKC_SEX_CATEGORI check (SEX in ('Men','Woman')),
   constraint PK_CATEGORIES primary key nonclustered (CATEGORYID)
)
go

/*==============================================================*/
/* Table: CITIES                                                */
/*==============================================================*/
create table CITIES (
   COUNTRYCODE          char(3)              not null,
   CITYID               numeric              identity,
   CITYNAME             varchar(20)          not null,
   constraint PK_CITIES primary key nonclustered (COUNTRYCODE, CITYID)
)
go

/*==============================================================*/
/* Index: CITY_OF_FK                                            */
/*==============================================================*/
create index CITY_OF_FK on CITIES (
COUNTRYCODE ASC
)
go

/*==============================================================*/
/* Table: COACHES                                               */
/*==============================================================*/
create table COACHES (
   PERSONID             numeric              not null,
   constraint PK_COACHES primary key (PERSONID)
)
go

/*==============================================================*/
/* Table: COMPETITIONS                                          */
/*==============================================================*/
create table COMPETITIONS (
   COMPETITIONID        numeric              identity,
   COMPETITIONNAME      varchar(20)          not null,
   constraint PK_COMPETITIONS primary key nonclustered (COMPETITIONID)
)
go

/*==============================================================*/
/* Table: COUNTRIES                                             */
/*==============================================================*/
create table COUNTRIES (
   COUNTRYCODE          char(3)              not null,
   COUNTRYNAME          varchar(20)          not null,
   constraint PK_COUNTRIES primary key nonclustered (COUNTRYCODE)
)
go

/*==============================================================*/
/* Table: DISCIPLINES                                           */
/*==============================================================*/
create table DISCIPLINES (
   DISCIPLINESID        numeric              identity,
   DISCIPLINENAME       varchar(20)          not null,
   constraint PK_DISCIPLINES primary key nonclustered (DISCIPLINESID)
)
go

/*==============================================================*/
/* Table: DISCIPLINE_CATEGORIES                                 */
/*==============================================================*/
create table DISCIPLINE_CATEGORIES (
   CATEGORYID           numeric              not null,
   DISCIPLINESID        numeric              not null,
   constraint PK_DISCIPLINE_CATEGORIES primary key (CATEGORYID, DISCIPLINESID)
)
go

/*==============================================================*/
/* Index: IS_CATEGORIZE_FK                                      */
/*==============================================================*/
create index IS_CATEGORIZE_FK on DISCIPLINE_CATEGORIES (
CATEGORYID ASC
)
go

/*==============================================================*/
/* Index: IS_DIVIDED_IN_FK                                      */
/*==============================================================*/
create index IS_DIVIDED_IN_FK on DISCIPLINE_CATEGORIES (
DISCIPLINESID ASC
)
go

/*==============================================================*/
/* Table: EDITIONS                                              */
/*==============================================================*/
create table EDITIONS (
   EDITIONID            numeric              identity,
   COMPETITIONID        numeric              not null,
   STADIUMID            numeric              not null,
   YEAR                 int                  not null,
   constraint PK_EDITIONS primary key nonclustered (EDITIONID)
)
go

/*==============================================================*/
/* Index: IS_DIVIDED_INTO_FK                                    */
/*==============================================================*/
create index IS_DIVIDED_INTO_FK on EDITIONS (
COMPETITIONID ASC
)
go

/*==============================================================*/
/* Index: HOSTED_AT_FK                                          */
/*==============================================================*/
create index HOSTED_AT_FK on EDITIONS (
STADIUMID ASC
)
go

/*==============================================================*/
/* Table: EVENTS                                                */
/*==============================================================*/
create table EVENTS (
   EVENTID              numeric              identity,
   EDITIONID            numeric              not null,
   CATEGORYID           numeric              not null,
   DISCIPLINESID        numeric              not null,
   STAGE                varchar(20)          not null,
   DATE                 datetime             not null,
   constraint PK_EVENTS primary key nonclustered (EVENTID)
)
go

/*==============================================================*/
/* Index: CONSIST_OF_FK                                         */
/*==============================================================*/
create index CONSIST_OF_FK on EVENTS (
EDITIONID ASC
)
go

/*==============================================================*/
/* Index: IS_ABOUT_FK                                           */
/*==============================================================*/
create index IS_ABOUT_FK on EVENTS (
CATEGORYID ASC,
DISCIPLINESID ASC
)
go

/*==============================================================*/
/* Table: EVENT__PARTICIPANTS                                   */
/*==============================================================*/
create table EVENT__PARTICIPANTS (
   EVENTID              numeric              not null,
   REGISTRATIONID       numeric              not null,
   LANENUMBER           smallint             null,
   TIMEMARK             time                 null,
   FINISHINGPOSITION    smallint             null,
   BIBNUMBER            smallint             null,
   constraint PK_EVENT__PARTICIPANTS primary key (EVENTID, REGISTRATIONID)
)
go

/*==============================================================*/
/* Index: EVENT_ATHLETES_FK                                     */
/*==============================================================*/
create index EVENT_ATHLETES_FK on EVENT__PARTICIPANTS (
EVENTID ASC
)
go

/*==============================================================*/
/* Index: REGISTRATION_EVENTS_FK                                */
/*==============================================================*/
create index REGISTRATION_EVENTS_FK on EVENT__PARTICIPANTS (
REGISTRATIONID ASC
)
go

/*==============================================================*/
/* Table: PERSONS                                               */
/*==============================================================*/
create table PERSONS (
   PERSONID             numeric              identity,
   COUNTRYCODE          char(3)              not null,
   PERSONNAME           varchar(20)          not null,
   DATE_OF_BIRTH        datetime             not null,
   constraint PK_PERSONS primary key nonclustered (PERSONID)
)
go

/*==============================================================*/
/* Index: NATIONALITY_FK                                        */
/*==============================================================*/
create index NATIONALITY_FK on PERSONS (
COUNTRYCODE ASC
)
go

/*==============================================================*/
/* Table: STADIUMS                                              */
/*==============================================================*/
create table STADIUMS (
   STADIUMID            numeric              identity,
   COUNTRYCODE          char(3)              not null,
   CITYID               numeric              not null,
   STADIUMNAME          varchar(20)          not null,
   TYPE                 varchar(20)          not null
      constraint CKC_TYPE_STADIUMS check (TYPE in ('Indoor','Outdoor')),
   constraint PK_STADIUMS primary key nonclustered (STADIUMID)
)
go

/*==============================================================*/
/* Index: CITY_STADIUMS_FK                                      */
/*==============================================================*/
create index CITY_STADIUMS_FK on STADIUMS (
COUNTRYCODE ASC,
CITYID ASC
)
go

/*==============================================================*/
/* Table: TRAINED_BY                                            */
/*==============================================================*/
create table TRAINED_BY (
   HISTORYID            numeric              identity,
   ATHLETEID            numeric              not null,
   COACHID              numeric              not null,
   STARTDATE            datetime             not null,
   ENDDATE              datetime             null,
   constraint PK_TRAINED_BY primary key nonclustered (HISTORYID)
)
go

/*==============================================================*/
/* Index: COACH_OF_ATHLETE_FK                                   */
/*==============================================================*/
create index COACH_OF_ATHLETE_FK on TRAINED_BY (
COACHID ASC
)
go

/*==============================================================*/
/* Index: ATHLETE_OF_COACH_FK                                   */
/*==============================================================*/
create index ATHLETE_OF_COACH_FK on TRAINED_BY (
ATHLETEID ASC
)
go

/*==============================================================*/
/* Table: WORLD_RECORDS                                         */
/*==============================================================*/
create table WORLD_RECORDS (
   WORLDRECORD_ID2      numeric              identity,
   EVENTID              numeric              not null,
   REGISTRATIONID       numeric              not null,
   ISCURRENT            bit                  not null,
   constraint PK_WORLD_RECORDS primary key nonclustered (WORLDRECORD_ID2)
)
go

/*==============================================================*/
/* Index: SETS_RECORD_FK                                        */
/*==============================================================*/
create index SETS_RECORD_FK on WORLD_RECORDS (
EVENTID ASC,
REGISTRATIONID ASC
)
go

alter table ATHLETES
   add constraint FK_ATHLETES_IS_A_TYPE_PERSONS foreign key (PERSONID)
      references PERSONS (PERSONID)
go

alter table ATHLETES_DISCIPLINES_REGISTRATION
   add constraint FK_ATHLETES_REGISTRATION foreign key (ATHLETEID)
      references ATHLETES (PERSONID)
go

alter table ATHLETES_DISCIPLINES_REGISTRATION
   add constraint FK_REGISTRATIONS_DISCIPLINES_CATEGORIES foreign key (CATEGORYID, DISCIPLINESID)
      references DISCIPLINE_CATEGORIES (CATEGORYID, DISCIPLINESID)
go

alter table ATHLETES_DISCIPLINES_REGISTRATION
   add constraint FK_REGISTRATION_EDITIONS foreign key (EDITIONID)
      references EDITIONS (EDITIONID)
go

alter table CITIES
   add constraint FK_CITIES_CONTRIES foreign key (COUNTRYCODE)
      references COUNTRIES (COUNTRYCODE)
go

alter table COACHES
   add constraint FK_COACHES_IS_A_TYPE_PERSONS foreign key (PERSONID)
      references PERSONS (PERSONID)
go

alter table DISCIPLINE_CATEGORIES
   add constraint FK_DISCIPLINES_CATEGORIES foreign key (CATEGORYID)
      references CATEGORIES (CATEGORYID)
go

alter table DISCIPLINE_CATEGORIES
   add constraint FK_DISCIPLINES_IS_DIVIDE foreign key (DISCIPLINESID)
      references DISCIPLINES (DISCIPLINESID)
go

alter table EDITIONS
   add constraint FK_EDITIONS_STADIUMS foreign key (STADIUMID)
      references STADIUMS (STADIUMID)
go

alter table EDITIONS
   add constraint FK_EDITIONS_COMPETITIONS foreign key (COMPETITIONID)
      references COMPETITIONS (COMPETITIONID)
go

alter table EVENTS
   add constraint FK_EVENTS_EDITIONS foreign key (EDITIONID)
      references EDITIONS (EDITIONID)
go

alter table EVENTS
   add constraint FK_EVENTS_IS_ABOUT_DISCIPLI foreign key (CATEGORYID, DISCIPLINESID)
      references DISCIPLINE_CATEGORIES (CATEGORYID, DISCIPLINESID)
go

alter table EVENT__PARTICIPANTS
   add constraint FK_EVENT_PARTICIPANTS foreign key (EVENTID)
      references EVENTS (EVENTID)
go

alter table EVENT__PARTICIPANTS
   add constraint FK_EVENT__REGISTRATION foreign key (REGISTRATIONID)
      references ATHLETES_DISCIPLINES_REGISTRATION (REGISTRATIONID)
go

alter table PERSONS
   add constraint FK_PERSONS_NATIONALITY foreign key (COUNTRYCODE)
      references COUNTRIES (COUNTRYCODE)
go

alter table STADIUMS
   add constraint FK_STADIUMS_CITY foreign key (COUNTRYCODE, CITYID)
      references CITIES (COUNTRYCODE, CITYID)
go

alter table TRAINED_BY
   add constraint FK_ATHLETE_COACH foreign key (ATHLETEID)
      references ATHLETES (PERSONID)
go

alter table TRAINED_BY
   add constraint FK_COACH_ATLHETE foreign key (COACHID)
      references COACHES (PERSONID)
go

alter table WORLD_RECORDS
   add constraint FK_WORLD_RECORD_EVENTS foreign key (EVENTID, REGISTRATIONID)
      references EVENT__PARTICIPANTS (EVENTID, REGISTRATIONID)
go

