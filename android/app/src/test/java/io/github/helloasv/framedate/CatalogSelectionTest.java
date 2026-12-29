package io.github.helloasv.framedate;

import static org.junit.Assert.*;
import org.json.JSONObject;
import org.junit.Test;

public class CatalogSelectionTest {
  private JSONObject catalog(String edition) throws Exception {
    JSONObject root = new JSONObject("{\"version\":1,\"cards\":[{\"id\":\"sample\","
        + "\"tag\":\"everyday\",\"zh\":\"测试\",\"en\":\"Test\",\"by\":\"日帧\",\"art\":0}],\"days\":{}}");
    if (edition != null) root.put("edition", edition);
    return root;
  }

  @Test public void naturalComponentsDoNotUseLexicalOrIntegerComparison() {
    assertTrue(Catalog.compareEdition("2026.12.29.10", "2026.12.29.5") > 0);
    assertTrue(Catalog.compareEdition("99999999999999999999999", "2147483647") > 0);
    assertEquals(0, Catalog.compareEdition("2026.012.29.5.0", "2026.12.29.5"));
    assertTrue(Catalog.compareEdition("2026.12.30", "2026.12.29.999") > 0);
    assertTrue(Catalog.compareEdition("", "0") < 0);
    assertEquals(0, Catalog.compareEdition("", ""));
  }

  @Test public void bundleWinsOlderLegacyAndEqualCaches() throws Exception {
    JSONObject bundled = catalog("2026.12.29.5");
    for (String edition : new String[] {null, "2026.12.29.4", "2026.12.29.5", "2026.12.29.5.0"})
      assertSame(bundled, Catalog.preferred(bundled, catalog(edition)));
    assertSame(bundled, Catalog.preferred(bundled, null));
    JSONObject legacy = catalog(null);
    assertSame(legacy, Catalog.preferred(legacy, catalog(null)));
  }

  @Test public void genuinelyNewerCacheIsKept() throws Exception {
    JSONObject newer = catalog("2026.12.29.10");
    assertSame(newer, Catalog.preferred(catalog("2026.12.29.5"), newer));
    assertSame(newer, Catalog.preferred(catalog(null), newer));
  }

  @Test public void invalidCandidatesCannotHideValidContent() throws Exception {
    JSONObject valid = catalog("2026.12.29.5");
    JSONObject damaged = catalog("2026.12.29.99");
    damaged.remove("cards");
    assertSame(valid, Catalog.preferred(valid, damaged));
    assertSame(valid, Catalog.preferred(damaged, valid));
    assertSame(valid, Catalog.preferred(null, valid));
    assertNull(Catalog.preferred(damaged, new JSONObject()));
    assertNull(Catalog.preferred(null, null));
  }

  @Test public void malformedEditionsAreInvalidRatherThanNewer() throws Exception {
    JSONObject bundled = catalog("2026.12.29.5");
    for (String edition : new String[] {"", "-1", "2026..5", "2026.5.", "1e9", " 2026", "2026.a"})
      assertSame(bundled, Catalog.preferred(bundled, catalog(edition)));
    JSONObject numeric = catalog(null).put("edition", 9999);
    assertSame(bundled, Catalog.preferred(bundled, numeric));
  }

  @Test public void refreshGateRejectsDowngradesAndAcceptsRecovery() throws Exception {
    // MainActivity checks this identity again under the write lock before AtomicFile.startWrite.
    JSONObject current = catalog("2026.12.29.10");
    for (String edition : new String[] {null, "2026.12.29.5", "2026.12.29.10"}) {
      JSONObject incoming = catalog(edition);
      assertNotSame(incoming, Catalog.preferred(current, incoming));
    }
    JSONObject incoming = catalog("2026.12.30");
    assertSame(incoming, Catalog.preferred(current, incoming));
    assertSame(incoming, Catalog.preferred(new JSONObject(), incoming));
    JSONObject legacy = catalog(null);
    assertSame(legacy, Catalog.preferred(new JSONObject(), legacy));
  }
}
