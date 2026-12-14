@EndUserText.label: 'DocHub search result'
@ObjectModel.query.implementedBy: 'ABAP:ZCL_DH_Q_SEARCH'
@UI: {
  headerInfo: { typeName: 'Document', typeNamePlural: 'Documents',
                title: { type: #STANDARD, value: 'Title' },
                description: { type: #STANDARD, value: 'DocTypeText' } },
  presentationVariant: [{ sortOrder: [{ by: 'ChangedAt', direction: #DESC }] }]
}
@Search.searchable: true
// Filtreler: DocType eq, FolderId eq (alt klasörler ve otomatik bağlantı dahil), Status eq (varsayılan A ve D),
// RepoId eq, SectorId eq, DispStatus eq (D/F/J/A/S), $search.
// İndeks koşulları: IndexFilter eq '<JSON>', JSON [{"field","op":"EQ|NE|GT|LT|GE|LE|CP|BT","low","high"}].
// IndexFilter bir parametre değil, süzülebilir alandır: Fiori Elements liste raporu düz varlık kümesine bağlanır.
define custom entity ZC_DH_SearchResult
{
      @UI.hidden: true
  key DocId       : sysuuid_x16;
      @UI: { lineItem: [{ position: 20 }], selectionField: [{ position: 10 }] }
      @ObjectModel.text.element: ['DocTypeText']
      @EndUserText.label: 'Document Type'
      DocType     : zdh_doctype;
      @UI.hidden: true
      DocTypeText : zdh_text;
      @UI.lineItem: [{ position: 10 }]
      @Search.defaultSearchElement: true
      @EndUserText.label: 'Title'
      Title       : abap.char(120);
      @UI.lineItem: [{ position: 30 }]
      @ObjectModel.text.element: ['OrgText']
      @EndUserText.label: 'Organization'
      OrgId       : sysuuid_x16;
      @UI.hidden: true
      OrgText     : zdh_text;
      @UI.selectionField: [{ position: 20 }]
      @EndUserText.label: 'Folder'
      FolderId    : sysuuid_x16;
      @UI.lineItem: [{ position: 50 }]
      @EndUserText.label: 'Version'
      CurVer      : abap.int4;
      @UI.lineItem: [{ position: 60 }]
      @EndUserText.label: 'Changed At'
      ChangedAt   : timestampl;
      @UI: { lineItem: [{ position: 40 }], selectionField: [{ position: 30 }] }
      @Consumption.filter.defaultValue: 'A'
      @EndUserText.label: 'Status'
      Status      : zdh_doc_status;
      @EndUserText.label: 'Created At'
      CreatedAt   : timestampl;
      @EndUserText.label: 'Content Repository'
      RepoId      : zdh_repo_id;
      @EndUserText.label: 'SAP Object'
      SapObj      : abap.char(10);
      @EndUserText.label: 'Object Key'
      ObjKey      : abap.char(70);
      @EndUserText.label: 'Sector'
      SectorId    : sysuuid_x16;
      @EndUserText.label: 'Unit Path'
      OrgPath     : abap.sstring(255);
      @EndUserText.label: 'File Format'
      FileFormat  : abap.char(10);
      @EndUserText.label: 'File Size'
      FileSize    : abap.int8;
      // D taslak, F akışta, J reddedildi, A arşivlendi.
      @EndUserText.label: 'Display Status'
      DispStatus  : abap.char(1);
      // S SAP nesnesine bağlı, H yalnız DocHub.
      @EndUserText.label: 'Source'
      Source      : abap.char(1);
      @EndUserText.label: 'Folder'
      FolderText  : zdh_text;
      // Hukuki kilit (M8).
      @EndUserText.label: 'Legal Hold'
      Hold        : abap_boolean;
      // Filtre çubuğunda gizli; belge gezgininin faset paneli koşulları çip olarak gösterir.
      @EndUserText.label: 'Index Conditions'
      IndexFilter : abap.sstring(1333);
}
