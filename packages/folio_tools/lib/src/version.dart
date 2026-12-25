/// Release version of CrispFolio and the GitHub commit the build came from.
///
/// `GIT_HASH` is supplied by the build scripts and workflows:
///   flutter build web --dart-define=GIT_HASH="$(git rev-parse --short HEAD)"
///   dart compile exe ... -DGIT_HASH="$(git rev-parse --short HEAD)"
const folioVersion = '0.2.0';
const folioBuild = '2';
const folioGitHash = String.fromEnvironment('GIT_HASH', defaultValue: 'local');
const folioVersionFull = '$folioVersion+$folioBuild';
const folioVersionLabel = '$folioVersionFull (gh $folioGitHash)';
