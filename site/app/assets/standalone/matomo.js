(function () {
  var config = document.currentScript.dataset;
  var _paq = window._paq = window._paq || [];

  _paq.push(['trackPageView']);
  _paq.push(['enableLinkTracking']);
  _paq.push(['setTrackerUrl', config.trackerUrl + 'matomo.php']);
  _paq.push(['setSiteId', config.siteId]);

  var tracker = document.createElement('script');
  var firstScript = document.getElementsByTagName('script')[0];

  tracker.async = true;
  tracker.src = config.trackerUrl + 'matomo.js';
  firstScript.parentNode.insertBefore(tracker, firstScript);
})();
