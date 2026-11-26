// Read the result links of the current Google or Kagi query from Alfred's WebKit
// accessibility tree. No network requests, browser history or cookie access.
#import <Cocoa/Cocoa.h>
#import <ApplicationServices/ApplicationServices.h>

static id attribute(AXUIElementRef node, CFStringRef key) {
    CFTypeRef value = NULL;
    AXUIElementCopyAttributeValue(node, key, &value);
    return CFBridgingRelease(value);
}

static NSArray *children(AXUIElementRef node) {
    return attribute(node, kAXChildrenAttribute) ?: @[];
}

// One cross-process call per node for the common role/children pair.
// Unsupported attributes are AXValue errors, not Objective-C arrays/strings.
static NSArray *attributes(AXUIElementRef node, NSArray *keys) {
    CFArrayRef values = NULL;
    AXError err = AXUIElementCopyMultipleAttributeValues(node, (__bridge CFArrayRef)keys, 0, &values);
    NSArray *batch = CFBridgingRelease(values);
    if (err == kAXErrorSuccess && batch.count == keys.count) return batch;
    NSMutableArray *fallback = [NSMutableArray arrayWithCapacity:keys.count];
    for (NSString *key in keys)
        [fallback addObject:attribute(node, (__bridge CFStringRef)key) ?: NSNull.null];
    return fallback;
}

static NSURL *urlOf(AXUIElementRef node) {
    id value = attribute(node, kAXURLAttribute);
    if ([value isKindOfClass:NSURL.class]) return value;
    return [value isKindOfClass:NSString.class] ? [NSURL URLWithString:value] : nil;
}

static NSString *queryValue(NSURL *url, NSString *name) {
    NSURLComponents *parts = [NSURLComponents componentsWithURL:url resolvingAgainstBaseURL:NO];
    parts.percentEncodedQuery = [parts.percentEncodedQuery stringByReplacingOccurrencesOfString:@"+" withString:@"%20"];
    for (NSURLQueryItem *item in parts.queryItems)
        if ([item.name isEqual:name]) return item.value;
    return nil;
}

static BOOL isGoogleSearchHost(NSString *host) {
    return [@[@"www.google.com",@"google.com",@"www.google.co.uk",@"google.co.uk"] containsObject:host ?: @""];
}

static BOOL searchPage(NSURL *url, NSString *engine, NSString *query) {
    if (![url.scheme.lowercaseString isEqual:@"https"] || ![@[@"/search",@"/search/"] containsObject:url.path ?: @""]) return NO;
    NSString *host = url.host.lowercaseString;
    BOOL correctHost = [engine isEqual:@"kagi"] ? [host isEqual:@"kagi.com"] : isGoogleSearchHost(host);
    return correctHost && [queryValue(url,@"q") isEqual:query];
}

static NSURL *destination(NSURL *link, NSString *engine) {
    if (!link) return nil;
    if ([engine isEqual:@"google"] && isGoogleSearchHost(link.host.lowercaseString)) {
        if (![link.path isEqual:@"/url"]) return nil;
        NSString *target = queryValue(link,@"url") ?: queryValue(link,@"q");
        link = target.length ? [NSURL URLWithString:target] : nil;
    }
    NSString *host = link.host.lowercaseString;
    if (!host.length || link.user || link.password || ![@[@"https",@"http"] containsObject:link.scheme.lowercaseString ?: @""]) return nil;
    if ([engine isEqual:@"kagi"] && [host isEqual:@"kagi.com"] && [link.path isEqual:@"/search"]) return nil;
    return link;
}

static NSString *titleOf(AXUIElementRef node) {
    for (id text in attributes(node, @[@"AXTitle", @"AXDescription", @"AXValue"])) {
        if ([text isKindOfClass:NSString.class] && [text length])
            return [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    }
    return nil;
}

static void addResult(NSMutableArray *rows, NSMutableSet *seen, NSURL *link, NSString *title) {
    if (!link || !title.length) return;
    NSURLComponents *identity = [NSURLComponents componentsWithURL:link resolvingAgainstBaseURL:NO];
    identity.fragment = nil;
    if ([seen containsObject:identity.string]) return;
    [seen addObject:identity.string];
    [rows addObject:@{@"title":title, @"url":link.absoluteString}];
}

// A Google title is usually a heading inside a link; Kagi often uses a link
// inside a heading. Prefer Kagi's explicitly marked titles when available.
static void collect(AXUIElementRef node, NSString *engine, BOOL heading, NSURL *parentLink,
                    BOOL marked, NSMutableArray *rows, NSMutableSet *seen, NSMutableArray *primary,
                    NSMutableSet *primarySeen, int depth, NSUInteger *budget) {
    if (depth > 40 || !*budget || primary.count >= 35) return;
    if (rows.count >= 35 && [engine isEqual:@"google"]) return;
    --*budget;
    NSArray *tree = attributes(node, @[@"AXRole", @"AXChildren"]);
    id role = tree[0];
    if ([role isEqual:@"AXWebArea"] && depth > 0) return;
    heading |= [role isEqual:@"AXHeading"];
    NSURL *link = parentLink;
    if ([role isEqual:@"AXLink"]) {
        link = destination(urlOf(node),engine);
        if ([engine isEqual:@"kagi"]) {
            NSArray *classes = attribute(node, CFSTR("AXDOMClassList"));
            marked = [classes isKindOfClass:NSArray.class] && [classes containsObject:@"__sri_title_link"];
        }
    }
    if (link && (marked || heading)) {
        NSString *text = titleOf(node);
        if (text.length) {
            if (marked) addResult(primary,primarySeen,link,text);
            addResult(rows,seen,link,text);
            return;
        }
    }
    if (![tree[1] isKindOfClass:NSArray.class]) return;
    for (id child in tree[1])
        collect((__bridge AXUIElementRef)child,engine,heading,link,marked,rows,seen,primary,primarySeen,depth+1,budget);
}

static BOOL inspect(AXUIElementRef node, NSString *engine, NSString *query, NSMutableArray *rows, int depth) {
    if (depth > 12) return NO;
    NSString *role = attribute(node, kAXRoleAttribute);
    if ([role isEqual:@"AXWebArea"]) {
        if (!searchPage(urlOf(node),engine,query)) return NO;
        NSUInteger budget = 2200;
        NSMutableArray *primary = [NSMutableArray array];
        collect(node,engine,NO,nil,NO,rows,[NSMutableSet set],primary,[NSMutableSet set],0,&budget);
        if (primary.count) [rows setArray:primary];
        if (rows.count > 35) [rows removeObjectsInRange:NSMakeRange(35,rows.count-35)];
        return YES;
    }
    // Skip native result lists, editable fields, and other unrelated controls.
    if ([@[@"AXMenuBar",@"AXTable",@"AXOutline",@"AXCollection",@"AXList",@"AXTextField",@"AXButton",@"AXStaticText"] containsObject:role ?: @""]) return NO;
    for (id child in children(node))
        if (inspect((__bridge AXUIElementRef)child, engine, query, rows, depth+1)) return YES;
    return NO;
}

int main(int argc, const char **argv) {
    @autoreleasepool {
        if (argc != 3) return 2;
        NSMutableArray *rows = [NSMutableArray array];
        NSString *status = @"page";
        if (!AXIsProcessTrusted()) {
            status = @"permission";
        } else {
            NSRunningApplication *app = [NSRunningApplication runningApplicationsWithBundleIdentifier:@"com.runningwithcrayons.Alfred"].firstObject;
            if (app) {
                AXUIElementRef root = AXUIElementCreateApplication(app.processIdentifier);
                AXUIElementSetMessagingTimeout(root, 0.35);
                // Alfred's floating panel is exposed through AXChildren on
                // systems where AXFocusedWindow and AXWindows are both empty.
                NSString *engine = [NSString stringWithUTF8String:argv[1]];
                if (![@[@"google",@"kagi"] containsObject:engine]) { CFRelease(root); return 2; }
                NSString *query = [NSString stringWithUTF8String:argv[2]];
                // WebKit populates AX children lazily on the first AX request.
                for (int attempt = 0; attempt < 34; attempt++) {
                    if (inspect(root, engine, query, rows, 0)) {
                        status = rows.count ? @"ok" : @"empty";
                        if (rows.count) break;
                    }
                    [NSThread sleepForTimeInterval:MIN(0.24, 0.06 * (attempt + 1))];
                }
                CFRelease(root);
            }
        }
        NSData *json = [NSJSONSerialization dataWithJSONObject:@{@"status":status, @"rows":rows} options:0 error:NULL];
        [[NSFileHandle fileHandleWithStandardOutput] writeData:json];
    }
    return 0;
}
