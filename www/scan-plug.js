var exec = require('cordova/exec');

exports.echo = function (arg0, success, error) {
  exec(success, error, 'ScanPlug', 'echo', [arg0]);
};

exports.scan = function (success, error) {
  exec(success, error, 'ScanPlug', 'scanDocumentButton');
};


