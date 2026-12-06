// Reports the Chrome identity surfaces a page can observe from a worker. The
// window-only chrome namespace must not leak into this realm.
onmessage = function(event) {
  try {
    const connection = navigator.connection;
    postMessage({
      ok: true,
      chrome_type: typeof chrome,
      chrome_in_self: 'chrome' in self,
      chrome_descriptor_absent: Object.getOwnPropertyDescriptor(self, 'chrome') === undefined,
      chrome_constructor_type: typeof Chrome,
      chrome_app_constructor_type: typeof ChromeApp,
      chrome_constructor_in_self: 'Chrome' in self,
      chrome_app_constructor_in_self: 'ChromeApp' in self,
      user_agent: navigator.userAgent,
      user_agent_matches_page: navigator.userAgent === event.data.pageUserAgent,
      vendor: navigator.vendor,
      plugins: navigator.plugins,
      mime_types: navigator.mimeTypes,
      global_privacy_control: navigator.globalPrivacyControl,
      brands: navigator.userAgentData.brands,
      effective_type: connection.effectiveType,
      rtt: connection.rtt,
      downlink: connection.downlink,
      save_data: connection.saveData,
    });
  } catch (e) {
    postMessage({ ok: false, err: e.message });
  }
};
