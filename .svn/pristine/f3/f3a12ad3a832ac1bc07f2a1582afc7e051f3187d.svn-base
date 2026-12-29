#!/bin/sh

# fail when any codesign command fails
set -e

IDENTITY="BibDesk Signing Certificate"

if [ "$#" -gt 2 ]; then 
  IDENTITY="Developer ID Application: $1 ($2)"
elif [ "$#" -gt 1 ]; then
  IDENTITY="$1"
fi

BIBDESK_BUNDLE_PATH="${!#}"

if [[ "$IDENTITY" == "Developer ID Application:"* ]]; then
  CODESIGN_OPTIONS="-o runtime"
else
  CODESIGN_OPTIONS=
fi

BIBDESK_ENTITLEMENTS=$(dirname "$0")/BibDesk.entitlements
QLTHUMBNAILS_ENTITLEMENTS=$(dirname "$0")/BibDeskQuickLookThumbnails/BibDeskQuickLookThumbnails.entitlements
QLPREVIEW_ENTITLEMENTS=$(dirname "$0")/BibDeskQuickLookPreview/BibDeskQuickLookPreview.entitlements

# see https://mjtsai.com/blog/2021/02/18/code-signing-when-building-on-apple-silicon/
# and https://developer.apple.com/forums/thread/130855
CODESIGN_FLAGS="-v --timestamp -f"

CONTENTS_DIR="${BIBDESK_BUNDLE_PATH}/Contents"

# have to sign frameworks first
LOCATION="${CONTENTS_DIR}/Frameworks"
codesign ${CODESIGN_FLAGS} -s "${IDENTITY}" "${LOCATION}/AGRegex.framework"
codesign ${CODESIGN_FLAGS} -s "${IDENTITY}" "${LOCATION}/BTParse.framework"
codesign ${CODESIGN_FLAGS} -s "${IDENTITY}" "${LOCATION}/FileView.framework"
codesign ${CODESIGN_FLAGS} -s "${IDENTITY}" "${LOCATION}/SkimNotesBase.framework"
codesign ${CODESIGN_FLAGS} -s "${IDENTITY}" "${LOCATION}/yaz.framework"

SPARKLE_LOCATION="${LOCATION}/Sparkle.framework/Versions/Current"
codesign ${CODESIGN_FLAGS} ${CODESIGN_OPTIONS} -s "${IDENTITY}" -i "org.sparkle-project.Sparkle.Autoupdate" "${SPARKLE_LOCATION}/Autoupdate"
codesign ${CODESIGN_FLAGS} ${CODESIGN_OPTIONS} -s "${IDENTITY}" "${SPARKLE_LOCATION}/Updater.app"
codesign ${CODESIGN_FLAGS} -s "${IDENTITY}" "${LOCATION}/Sparkle.framework"

LOCATION="${CONTENTS_DIR}/Library"
codesign ${CODESIGN_FLAGS} ${CODESIGN_OPTIONS} -s "${IDENTITY}" "${LOCATION}/Spotlight/BibImporter.mdimporter/Contents/MacOS/BibImporter"
codesign ${CODESIGN_FLAGS} ${CODESIGN_OPTIONS} -s "${IDENTITY}" "${LOCATION}/QuickLook/BibDesk.qlgenerator/Contents/MacOS/BibDesk"

LOCATION="${CONTENTS_DIR}/PlugIns"
codesign ${CODESIGN_FLAGS} ${CODESIGN_OPTIONS} -s "${IDENTITY}" --entitlements "${QLTHUMBNAILS_ENTITLEMENTS}" "${LOCATION}/BibDeskQuickLookThumbnails.appex/Contents/MacOS/BibDeskQuickLookThumbnails"
codesign ${CODESIGN_FLAGS} ${CODESIGN_OPTIONS} -s "${IDENTITY}" --entitlements "${QLPREVIEW_ENTITLEMENTS}" "${LOCATION}/BibDeskQuickLookPreview.appex/Contents/MacOS/BibDeskQuickLookPreview"

LOCATION="${CONTENTS_DIR}/MacOS"
codesign ${CODESIGN_FLAGS} ${CODESIGN_OPTIONS} -s "${IDENTITY}" --identifier "edu.ucsd.cs.mmccrack.bibdesk.relaunch" "${LOCATION}/relaunch"

codesign ${CODESIGN_FLAGS} ${CODESIGN_OPTIONS} -s "${IDENTITY}" ${CODESIGN_OPTIONS:+--entitlements "${BIBDESK_ENTITLEMENTS}"} "${BIBDESK_BUNDLE_PATH}"
