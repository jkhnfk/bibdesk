// BDSKStringConstants.m
// BibDesk 
// Created by Michael McCracken, 2002
/*
 This software is Copyright (c) 2002
 Michael O. McCracken. All rights reserved.

 Redistribution and use in source and binary forms, with or without
 modification, are permitted provided that the following conditions
 are met:

 - Redistributions of source code must retain the above copyright
   notice, this list of conditions and the following disclaimer.

 - Redistributions in binary form must reproduce the above copyright
    notice, this list of conditions and the following disclaimer in
    the documentation and/or other materials provided with the
    distribution.

 - Neither the name of Michael O. McCracken nor the names of any
    contributors may be used to endorse or promote products derived
    from this software without specific prior written permission.

 THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
 "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
 LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
 A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
 OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
 SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
 LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
 DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
 THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
 (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
 OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
 */

#import "BDSKStringConstants.h"

#define BDSKAnnoteFieldNameKey @"BDSKAnnoteFieldName"

@implementation NSString (BDSKStringConstants)

+ (void)initializeStringConstants
{    
    // Hidden default to allow for JabRef interoperability; (RFE #1546931) this is an all-or-nothing switch.  Alternate would be to use a script hook to copy annote->review when closing an editor, but then you have lots of duplication.
    if ([[NSUserDefaults standardUserDefaults] stringForKey:BDSKAnnoteFieldNameKey] != nil)
        BDSKAnnoteString = [[[NSUserDefaults standardUserDefaults] stringForKey:BDSKAnnoteFieldNameKey] copy];
}

@end


NSString * const BDSKDefaultBibFileAliasKey = @"BDSKDefaultBibFileAliasKey";
NSString * const BDSKDefaultBibFileBookmarkKey = @"BDSKDefaultBibFileBookmarkKey";
NSString * const BDSKStartupBehaviorKey = @"Startup Behavior";
NSString * const BDSKLastOpenFileNamesKey = @"Last Open FileNames";
NSString * const BDSKEmailTemplateKey = @"BDSKEmailTemplateKey";
NSString * const BDSKShouldUseTemplateFileKey = @"Write template file when saving";
NSString * const BDSKShowingPreviewKey = @"Showing Preview";
NSString * const BDSKFilterFieldHistoryKey = @"Open using filter command history";
NSString * const BDSKEditorShouldCheckSpellingContinuouslyKey = @"Check spelling continuously while editing";
NSString * const BDSKIgnoredSortTermsKey = @"Terms ignored when sorting";
NSString * const BDSKEditorFormShouldAutoCompleteKey = @"BDSKEditorFormShouldAutoCompleteKey";
NSString * const BDSKReadExtendedAttributesKey = @"BDSKReadExtendedAttributesKey";
NSString * const BDSKShouldUsePDFMetadataKey = @"BDSKShouldUsePDFMetadata";
NSString * const BDSKShouldParsePDFToGeneratePubMedSearchTermKey = @"BDSKShouldParsePDFToGeneratePubMedSearchTerm";

NSString * const BDSKIntersectGroupsKey = @"BDSKIntersectGroupsKey";
NSString * const BDSKSearchGroupBookmarksKey = @"BDSKSearchGroupBookmarksKey";
NSString * const BDSKSearchMenuTagKey = @"BDSKSearchMenuTagKey";
NSString * const BDSKQuickSearchFieldsKey = @"BDSKQuickSearchFields";

NSString * const BDSKStringEncodingsKey = @"BDSKStringEncodingsKey";
NSString * const BDSKDefaultStringEncodingKey = @"Default string encoding for opening and saving";
NSString * const BDSKShouldTeXifyWhenSavingAndCopyingKey = @"TeXify characters when saving or copying BibTeX";
NSString * const BDSKTeXPreviewFileEncodingKey = @"Character encoding for TeX preview file";

NSString * const BDSKTeXBinPathKey = @"TeX Binary Path";
NSString * const BDSKBibTeXBinPathKey = @"BibTeX Binary Path";
NSString * const BDSKBibTeXStyleKey = @"BibTeX Style";
NSString * const BDSKUsesTeXKey = @"Uses TeX";

NSString * const BDSKDragCopyDefaultKey = @"BDSKDragCopyDefaultKey";
NSString * const BDSKDefaultDragCopyTemplateKey = @"BDSKDefaultDragCopyTemplateKey";
NSString * const BDSKAlternateDragCopyTypeKey = @"BDSKAlternateDragCopyTypeKey";
NSString * const BDSKAlternateDragCopyTemplateKey = @"BDSKAlternateDragCopyTemplateKey";
NSString * const BDSKEditOnPasteKey = @"Edit on Paste";
NSString * const BDSKDownloadImportedURLsKey = @"BDSKDownloadImportedURLs";
NSString * const BDSKReplaceDownloadedURLsKey = @"BDSKReplaceDownloadedURLs";
NSString * const BDSKURLTypesToDownloadKey = @"BDSKURLTypesToDownload";
NSString * const BDSKSeparateCiteKey = @"Separate Cite";
NSString * const BDSKCitePrependTildeKey = @"Cite Prepend Tilde";
NSString * const BDSKCiteStringKey = @"Cite String";
NSString * const BDSKCiteStartBracketKey = @"Citation Start Bracket";
NSString * const BDSKCiteEndBracketKey = @"Citation End Bracket";

NSString * const BDSKCiteKeyFormatKey = @"Cite Key Format";
NSString * const BDSKCiteKeyFormatPresetKey = @"Cite Key Format Preset";
NSString * const BDSKCiteKeyAutogenerateKey = @"Cite Key Autogenerate";
NSString * const BDSKCiteKeyAutogenerateExistingKey = @"Cite Key Autogenerate Existing";
NSString * const BDSKCiteKeyLowercaseKey = @"Cite Key Generate Lowercase";
NSString * const BDSKCiteKeyCleanOptionKey = @"Cite Key Clean Braces or TeX";

NSString * const BDSKShownColsNamesKey = @"Shown Column Names";
NSString * const BDSKColumnWidthsKey = @"Column Widths by Name";
NSString * const BDSKDefaultSortedTableColumnKey = @"Default table column to sort new documents";
NSString * const BDSKDefaultSortedTableColumnIsDescendingKey = @"Default table column sort order";
NSString * const BDSKDefaultSubsortedTableColumnKey = @"Default table column to subsort new documents";
NSString * const BDSKDefaultSubsortedTableColumnIsDescendingKey = @"Default table column subsort order";
NSString * const BDSKSortGroupsKey = @"BDSKSortGroupsKey";
NSString * const BDSKSortGroupsDescendingKey = @"BDSKSortGroupsDescendingKey";

NSString * const BDSKShowStatusBarKey = @"Show Status Bar";
NSString * const BDSKShowEditorStatusBarKey = @"Show Editor Status Bar";
NSString * const BDSKShowFindStatusBarKey = @"Show Find Status Bar";

NSString * const BDSKMainTableViewFontNameKey = @"BDSKMainTableViewFontName";
NSString * const BDSKMainTableViewFontSizeKey = @"BDSKMainTableViewFontSize";
NSString * const BDSKGroupTableViewFontNameKey = @"BDSKGroupTableViewFontName";
NSString * const BDSKGroupTableViewFontSizeKey = @"BDSKGroupTableViewFontSize";
NSString * const BDSKPersonTableViewFontNameKey = @"BDSKPersonTableViewFontName";
NSString * const BDSKPersonTableViewFontSizeKey = @"BDSKPersonTableViewFontSize";
NSString * const BDSKEditorFontNameKey = @"BDSKEditorFontName";
NSString * const BDSKEditorFontSizeKey = @"BDSKEditorFontSize";
NSString * const BDSKFileContentSearchTableViewFontNameKey = @"BDSKFileContentSearchTableViewFontName";
NSString * const BDSKFileContentSearchTableViewFontSizeKey = @"BDSKFileContentSearchTableViewFontSize";
NSString * const BDSKOrphanedFilesTableViewFontNameKey = @"BDSKOrphanedFilesTableViewFontName";
NSString * const BDSKOrphanedFilesTableViewFontSizeKey = @"BDSKOrphanedFilesTableViewFontSize";
NSString * const BDSKPreviewMaxNumberKey = @"Maximum Number of Items in Preview Pane";
NSString * const BDSKBottomPreviewDisplayKey = @"BDSKBottomPreviewDisplayKey";
NSString * const BDSKBottomPreviewDisplayTemplateKey = @"BDSKBottomPreviewDisplayTemplateKey";
NSString * const BDSKSidePreviewDisplayKey = @"BDSKSidePreviewDisplayKey";
NSString * const BDSKSidePreviewDisplayTemplateKey = @"BDSKSidePreviewDisplayTemplateKey";

NSString * const BDSKPreviewPDFScaleFactorKey = @"Preview PDF Scale Factor";
NSString * const BDSKPreviewLinkedFileScaleFactorKey = @"Preview Linked File Scale Factor";

NSString * const BDSKBottomPreviewScaleFactorKey = @"BDSKBottomPreviewScaleFactorKey";
NSString * const BDSKSidePreviewScaleFactorKey = @"BDSKSidePreviewScaleFactorKey";
NSString * const BDSKBottomFileViewIconScaleKey = @"BDSKBottomFileViewIconScaleKey";
NSString * const BDSKBottomFileViewDisplayModeKey = @"BDSKBottomFileViewDisplayModeKey";
NSString * const BDSKSideFileViewIconScaleKey = @"BDSKSideFileViewIconScaleKey";
NSString * const BDSKSideFileViewDisplayModeKey = @"BDSKSideFileViewDisplayModeKey";
NSString * const BDSKEditorFileViewIconScaleKey = @"BDSKEditorFileViewIconScaleKey";
NSString * const BDSKEditorFileViewDisplayModeKey = @"BDSKEditorFileViewDisplayModeKey";

NSString * const BDSKDefaultFieldsKey = @"Default Fields";
NSString * const BDSKLocalFileFieldsKey = @"Local File Fields";
NSString * const BDSKRemoteURLFieldsKey = @"Remote URL Fields";
NSString * const BDSKRatingFieldsKey = @"Rating fields";
NSString * const BDSKBooleanFieldsKey = @"Boolean fields";
NSString * const BDSKTriStateFieldsKey = @"Three state fields";
NSString * const BDSKCitationFieldsKey = @"Citation fields";
NSString * const BDSKPersonFieldsKey = @"Person fields";
NSString * const BDSKDefaultViewersKey = @"BDSKDefaultViewersKey";

NSString * const BDSKUseLocalUrlAndUrlKey = @"BDSKUseLocalUrlAndUrlKey";
NSString * const BDSKAutomaticallyConvertURLFieldsKey = @"BDSKAutomaticallyConvertURLFieldsKey";
NSString * const BDSKRemoveConvertedLocalFileFieldsKey = @"BDSKRemoveConvertedLocalFileFieldsKey";
NSString * const BDSKRemoveConvertedRemoteURLFieldsKey = @"BDSKRemoveConvertedRemoteURLFieldsKey";

NSString * const BDSKLocalFileOptionKey = @"BDSKLocalFileOption";

NSString * const BDSKCustomCiteStringsKey = @"Custom CiteStrings";

NSString * const BDSKPubTypeStringKey = @"Current Publication Type String";

NSString * const BDSKShowWarningsKey = @"Show Warnings in Error Panel";
NSString * const BDSKWarnOnDeleteKey = @"BDSKWarnOnDelete";
NSString * const BDSKWarnOnRenameGroupKey = @"BDSKWarnOnRenameGroup";
NSString * const BDSKWarnOnRemovalFromGroupKey = @"BDSKWarnOnRemovalFromGroupKey";
NSString * const BDSKAskToTrashFilesKey = @"BDSKAskToTrashFilesKey";

NSString * const BDSKPapersFolderPathKey = @"Path to the papers folder";
NSString * const BDSKFilePapersAutomaticallyKey = @"File papers into the papers folder automatically";
NSString * const BDSKLocalFileFormatKey = @"BDSKLocalFileFormatKey";
NSString * const BDSKLocalFileFormatPresetKey = @"BDSKLocalFileFormatPresetKey";
NSString * const BDSKLocalFileLowercaseKey = @"BDSKLocalFileLowercaseKey";
NSString * const BDSKLocalFileCleanOptionKey = @"BDSKLocalFileCleanOptionKey";
NSString * const BDSKWarnOnMoveFolderKey = @"BDSKWarnOnMoveFolderKey";

NSString * const BDSKDuplicateBooktitleKey = @"Duplicate Booktitle for Crossref";
NSString * const BDSKForceDuplicateBooktitleKey = @"Overwrite Booktitle when Duplicating for Crossref";
NSString * const BDSKTypesForDuplicateBooktitleKey = @"Types for Duplicating Booktitle for Crossref";
NSString * const BDSKWarnOnEditInheritedKey = @"Warn on Editing Inherited Fields";
NSString * const BDSKAutoSortForCrossrefsKey = @"Automatically Sort for Crossrefs";

NSString * const BDSKLastVersionLaunchedKey = @"Last launched version number";
NSString * const BDSKShouldSaveNormalizedAuthorNamesKey = @"Save normalized names in BibTeX files";
NSString * const BDSKSaveAnnoteAndAbstractAtEndOfItemKey = @"Save Annote and Abstract at End of Item";
NSString * const BDSKBibStyleMacroDefinitionsKey = @"Macro definitions from bib style file";
NSString * const BDSKGlobalMacroDefinitionsKey = @"BDSKGlobalMacroDefinitionsKey";
NSString * const BDSKGlobalMacroFilesKey = @"BDSKGlobalMacroFilesKey";

NSString * const BDSKFindControllerLastFindAndReplaceFieldKey = @"Last field for find and replace";

NSString * const BDSKAutosaveOptionKey = @"BDSKAutosaveOptionKey";
NSString * const BDSKAutosaveTimeIntervalKey = @"BDSKAutosaveTimeIntervalKey";
NSString * const BDSKFileContentSearchSortDescriptorKey = @"BDSKFileContentSearchSortDescriptorKey";

NSString * const BDSKScriptHooksKey = @"Script Hooks";
NSString * const BDSKGroupFieldsKey = @"BDSKGroupFieldsKey";
NSString * const BDSKCurrentGroupFieldsKey = @"BDSKCurrentGroupFieldsKey";
NSString * const BDSKDefaultGroupFieldSeparatorKey = @"BDSKDefaultGroupFieldSeparatorKey";
NSString * const BDSKGroupFieldSeparatorCharactersKey = @"BDSKGroupFieldSeparatorCharactersKey";
NSString * const BDSKDefaultArrayJoinStringKey = @"BDSKDefaultArrayJoinString";

NSString * const BDSKTableHeaderImagesKey = @"BDSKTableHeaderImages";
NSString * const BDSKTableHeaderTitlesKey = @"BDSKTableHeaderTitles";
NSString * const BDSKTableCellImagesKey = @"BDSKTableCellImages";
NSString * const BDSKCiteseerHostKey = @"BDSKCiteseerHostKey";

NSString * const BDSKAuthorNameDisplayKey = @"BDSKAuthorNameDisplayKey";
NSString * const BDSKHideGroupCountKey = @"BDSKHideGroupCount";
NSString * const BDSKHideGroupHighlightsKey = @"BDSKHideGroupHighlights";
NSString * const BDSKShouldShareFilesKey = @"BDSKShouldShareFilesKey";
NSString * const BDSKShouldLookForSharedFilesKey = @"BDSKShouldLookForSharedFilesKey";
NSString * const BDSKSharingRequiresPasswordKey = @"BDSKBrowsingRequiresPasswordKey";
NSString * const BDSKSharingNameKey = @"BDSKSharingNameKey";
NSString * const BDSKWarnOnCiteKeyChangeKey = @"BDSKWarnOnCiteKeyChangeKey";
NSString * const BDSKSpotlightVersionInfoKey = @"BDSKSpotlightVersionInfo";

NSString * const BDSKDownloadsDirectoryKey = @"BDSKDownloadsDirectory";

#pragma mark Field name strings

NSString * BDSKAnnoteString = @"Annote";
NSString * const BDSKAbstractString = @"Abstract";
NSString * const BDSKRssDescriptionString = @"Rss-Description";
NSString * const BDSKLocalUrlString = @"Local-Url";
NSString * const BDSKUrlString = @"Url";
NSString * const BDSKAuthorString = @"Author";
NSString * const BDSKEditorString = @"Editor";
NSString * const BDSKTitleString = @"Title";
NSString * const BDSKChapterString = @"Chapter";
NSString * const BDSKContainerString = @"Container";  //See [BibItem container] for explanation
NSString * const BDSKYearString = @"Year";
NSString * const BDSKMonthString = @"Month";
NSString * const BDSKKeywordsString = @"Keywords";
NSString * const BDSKJournalString = @"Journal";
NSString * const BDSKVolumeString = @"Volume";
NSString * const BDSKNumberString = @"Number";
NSString * const BDSKSeriesString = @"Series";
NSString * const BDSKPagesString = @"Pages";
NSString * const BDSKBooktitleString = @"Booktitle";
NSString * const BDSKVolumetitleString = @"Volumetitle";
NSString * const BDSKPublisherString = @"Publisher";
NSString * const BDSKDateAddedString = @"Date-Added";
NSString * const BDSKDateModifiedString = @"Date-Modified";
NSString * const BDSKDateString = @"Date";
NSString * const BDSKPubDateString = @"Publication Date";
NSString * const BDSKCrossrefString = @"Crossref";
NSString * const BDSKRatingString = @"Rating";
NSString * const BDSKReadString = @"Read";
NSString * const BDSKTypeString = @"Type";
NSString * const BDSKAddressString = @"Address";
NSString * const BDSKInstitutionString = @"Institution";
NSString * const BDSKSchoolString = @"School";
NSString * const BDSKOrganizationString = @"Organization";
NSString * const BDSKLocationString = @"Location";
NSString * const BDSKDoiString = @"Doi";
NSString * const BDSKCiteseerUrlString = @"Citeseerurl";

NSString * const BDSKBibtexString = @"BibTeX";
NSString * const BDSKFirstAuthorString = @"1st Author";
NSString * const BDSKSecondAuthorString = @"2nd Author";
NSString * const BDSKThirdAuthorString = @"3rd Author";
NSString * const BDSKLastAuthorString = @"Last Author";
NSString * const BDSKFirstAuthorEditorString = @"1st Author or Editor";
NSString * const BDSKSecondAuthorEditorString = @"2nd Author or Editor";
NSString * const BDSKThirdAuthorEditorString = @"3rd Author or Editor";
NSString * const BDSKAuthorEditorString = @"Author or Editor";
NSString * const BDSKLastAuthorEditorString = @"Last Author or Editor";
NSString * const BDSKItemNumberString = @"Item Number";
NSString * const BDSKImportOrderString = @"Import Order";
NSString * const BDSKRelevanceString = @"Search Relevance";
NSString * const BDSKPubTypeString = @"BibTeX Type"; // this is used for -[BibItem setPubType:], not equivalent to @"Type"
NSString * const BDSKCiteKeyString = @"Cite Key";
NSString * const BDSKColorString = @"Bdsk-Color";
NSString * const BDSKColorLabelString = @"Color Label";
NSString * const BDSKLocalFileString = @"Local File";
NSString * const BDSKRemoteURLString = @"Remote URL";
NSString * const BDSKAllFieldsString = @"Any Field";
NSString * const BDSKFileContentSearchString = @"File Content";
NSString * const BDSKPersonString = @"Any Person";
NSString * const BDSKSkimNotesString = @"Skim Notes";

NSString * const BDSKArticleString = @"article";
NSString * const BDSKBookString = @"book";
NSString * const BDSKInbookString = @"inbook";
NSString * const BDSKIncollectionString = @"incollection";
NSString * const BDSKInproceedingsString = @"inproceedings";
NSString * const BDSKProceedingsString = @"proceedings";
NSString * const BDSKBookletString = @"booklet";
NSString * const BDSKManualString = @"manual";
NSString * const BDSKTechreportString = @"techreport";
NSString * const BDSKCommentedString = @"commented";
NSString * const BDSKConferenceString = @"conference";
NSString * const BDSKMiscString = @"misc";
NSString * const BDSKUnpublishedString = @"unpublished";
NSString * const BDSKMastersThesisString = @"mastersthesis";
NSString * const BDSKPhDThesisString = @"phdthesis";

#pragma mark ||  Notification name strings
NSNotificationName const BDSKDocumentFileURLDidChangeNotification = @"BDSKDocumentFileURLDidChangeNotification";
NSNotificationName const BDSKTableSelectionChangedNotification = @"BDSKTableSelectionChangedNotification";
NSNotificationName const BDSKGroupTableSelectionChangedNotification = @"BDSKGroupTableSelectionChangedNotification";
NSNotificationName const BDSKBibItemChangedNotification = @"BDSKBibItemChangedNotification";
NSNotificationName const BDSKNeedsToBeFiledChangedNotification = @"BDSKBibItemNeedsToBeFiledChangedNotification";
NSNotificationName const BDSKItemDownloadUpdatedNotification = @"BDSKItemDownloadUpdatedNotification";
NSNotificationName const BDSKItemDownloadFinishedNotification = @"BDSKItemDownloadFinishedNotification";
NSNotificationName const BDSKDocumentDidAddItemNotification = @"BDSKDocumentDidAddItemNotification";
NSNotificationName const BDSKDocumentWillRemoveItemNotification = @"BDSKDocumentWillRemoveItemNotification";
NSNotificationName const BDSKDocumentDidRemoveItemNotification = @"BDSKDocumentDidRemoveItemNotification";
NSNotificationName const BDSKMacroDefinitionChangedNotification = @"BDSKMacroDefinitionChangedNotification";
NSNotificationName const BDSKMacroTextFieldWindowWillCloseNotification = @"BDSKMacroTextFieldWindowWillCloseNotification";
NSNotificationName const BDSKBibTypeInfoChangedNotification = @"BDSKTypeInfoChangedNotification";
NSNotificationName const BDSKCustomFieldsChangedNotification = @"BDSKCustomFieldsChangedNotification";
NSNotificationName const BDSKSharingClientsChangedNotification = @"BDSKSharingClientsChangedNotification";
NSNotificationName const BDSKSharingClientUpdatedNotification = @"BDSKSharingClientUpdatedNotification";
NSNotificationName const BDSKExternalGroupUpdatedNotification = @"BDSKExternalGroupUpdatedNotification";
NSNotificationName const BDSKExternalGroupWillRemoveItemNotification = @"BDSKExternalGroupWillRemoveItemNotification";
NSNotificationName const BDSKWillRemoveExternalGroupsNotification = @"BDSKWillRemoveExternalGroupsNotification";
NSNotificationName const BDSKSharingPasswordChangedNotification = @"BDSKSharingPasswordChangedNotification";
NSNotificationName const BDSKDocumentControllerAddDocumentNotification = @"BDSKDocumentControllerAddDocumentNotification";
NSNotificationName const BDSKDocumentControllerRemoveDocumentNotification = @"BDSKDocumentControllerRemoveDocumentNotification";
NSNotificationName const BDSKDocumentControllerDidChangeMainDocumentNotification = @"BDSKDocumentControllerDidChangeMainDocumentNotification";
NSNotificationName const BDSKDocumentDidChangeLinkedFilesNotification = @"BDSKDocumentDidChangeLinkedFilesNotification";
NSNotificationName const BDSKEncodingsListChangedNotification = @"BDSKEncodingsListChangedNotification";
NSNotificationName const BDSKFlagsChangedNotification = @"BDSKFlagsChangedNotification";
NSNotificationName const BDSKOrphanedFilesFinderFinishedNotification = @"BDSKOrphanedFilesFinderFinishedNotification";
NSNotificationName const BDSKExportTemplatesChangedNotification = @"BDSKExportTemplatesChangedNotification";

#pragma mark Exception name strings

NSExceptionName const BDSKUnimplementedException = @"BDSKUnimplementedException";

/*
 
 ** Hidden pref keys **
 
 Last updated: 25/12/2024
 
 BDSKRemoveExtendedAttributesFromDocuments       bool    false
 BDSKDisableDocumentExtendedAttributes           bool    false
 BDSKDisableExportAttributes                     bool    false
 BDSKFieldsToWriteIfEmpty                        array   nil
 BDSKEnableSharingWithSelf                       bool    false   // developers only
 BDSKDisableRemoteChangeNotifications            bool    false
 BDSKSharingServerMaxConnections                 integer 0       // ignored if < 20
 BDSKShouldLogFilesAddedToMatchingSearchIndex    bool    false   // developers only
 BDSKUseXMLSpotlightCache                        bool    false   // developers only
 BDSKScriptMenuDisabled                          bool    false
 BDSKAnnoteFieldName                             string  nil
 BDSKDefaultAnimationTimeInterval                CGFloat 0.25    // set to zero to disable
 BDSKTableHeaderImages                           dict    nil
 BDSKTableHeaderTitles                           dict    nil
 BDSKTableCellImages                             dict    nil
 BDSKGroupFieldSeparatorCharactersKey            string  ";:,"
 BDSKDefaultGroupFieldSeparatorKey               string  "; "    // note trailing space!
 BDSKEditorFormShouldAutoCompleteKey             bool    true
 BDSKAdditionalFieldsToComplete                  array   nil
 BDSKReadExtendedAttributesKey                   bool    false   // read/write BibTeX to files
 BDSKShouldUsePDFMetadataKey                     bool    false   // reads standard PDF info
 BDSKAddISIXMLStringToAnnote                     bool    false
 BDSKDisableISITitleCasing                       bool    false
 BDSKISISourceXMLTagPriority                     array   nil
 BDSKISIURLFieldName                             string  nil     // assign ISI URL to specified field
 BDSKDefaultArrayJoinString                      string  "/"
 BDSKShouldUsePubMedMetadataKey                  bool    true    // treat filename as PMID
 BDSKDefaultBrowserKey                           string  nil
 BDSKSaveLinkedFilesAsRelativePathOnly           bool    false
 BDSKSaveLinkedFilesAsArchivedData               bool    false
 BDSKSaveLinkedFilesAsAlias                      bool    false
 BDSKEnableGoogleScholarWebParser                bool    false
 BDSKMatchAuthorNamesExactly                     bool    false
 
 */

