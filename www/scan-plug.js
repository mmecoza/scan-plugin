var exec = require('cordova/exec');

exports.echo = function (arg0, success, error) {
  exec(success, error, 'ScanPlug', 'echo', [arg0]);
};

exports.scan = function (success, error) {
  exec(success, error, 'ScanPlug', 'scanDocumentButton');
};
exports.getB64File = function (arg0, success, error) {
  exec(success, error, 'ScanPlug', 'getFileStr', [arg0]);
};
exports.listFiles = function ( success, error) {
  exec(success, error, 'ScanPlug', 'listTemporaryStorage', []);
};
// getTextFromURL
exports.getTextFromURL = function (arg0, success, error) {
  exec(success, error, 'ScanPlug', 'getTextFromURL', [arg0]);
};

