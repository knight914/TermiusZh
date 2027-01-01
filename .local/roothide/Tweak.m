// TermiusZh — Termius iOS 运行时简体中文汉化
// Based on emmaforge/TermiusChinese (MIT-style 学习交流项目) 的 UIKit 方案与词典，
// 增强：补充 Termius 8.3.1 的 SwiftUI 文字渲染层（UIFoundation NSCoreTypesetter）拦截，
// 解决 SwiftUI 页面（设置、空状态、按钮文案等）漏翻的问题。
//
// 设计约束：
// 1. 整句全匹配（首尾空格除外），不做子串替换，终端输出/主机名/用户名/命令不翻译。
// 2. 不 hook UITextView.text / UITextField.text。
// 3. 词典编译进 dylib，无外部文件依赖。
// 4. ObjC 运行时 swizzle，无 Logos / Substrate 依赖，ElleKit / RootHide 可用。

#import <UIKit/UIKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import "zh_dict.h"

static NSDictionary<NSString *, NSString *> *gTermiusZhDict = nil;

static NSString *TermiusZhTranslate(NSString *s) {
    if (!s || s.length == 0 || s.length > 500) return s;
    NSString *hit = gTermiusZhDict[s];
    if (hit) return hit;
    NSString *trimmed = [s stringByTrimmingCharactersInSet:
        [NSCharacterSet whitespaceCharacterSet]];
    if (trimmed.length == 0 || [trimmed isEqualToString:s]) return s;
    hit = gTermiusZhDict[trimmed];
    if (!hit) return s;
    NSUInteger lead = 0;
    while (lead < s.length && [s characterAtIndex:lead] == ' ') lead++;
    NSUInteger trail = 0;
    while (trail < s.length - lead &&
           [s characterAtIndex:(s.length - 1 - trail)] == ' ') trail++;
    return [NSString stringWithFormat:@"%@%@%@",
        [s substringToIndex:lead], hit,
        [s substringFromIndex:(s.length - trail)]];
}

static NSAttributedString *TermiusZhTranslateAttributed(NSAttributedString *a) {
    if (!a || a.length == 0) return a;
    NSString *t = TermiusZhTranslate(a.string);
    if (t == a.string || [t isEqualToString:a.string]) return a;
    NSDictionary *attrs = [a attributesAtIndex:0 effectiveRange:NULL];
    if (!attrs) return [[NSAttributedString alloc] initWithString:t];
    return [[NSAttributedString alloc] initWithString:t attributes:attrs];
}

static id TermiusZhTranslateAnyString(id obj) {
    if (!obj) return obj;
    if ([obj isKindOfClass:[NSAttributedString class]]) {
        return TermiusZhTranslateAttributed((NSAttributedString *)obj);
    }
    if ([obj isKindOfClass:[NSString class]]) {
        return TermiusZhTranslate((NSString *)obj);
    }
    return obj;
}

static void TermiusZhSwizzle(Class cls, SEL origSel, SEL newSel) {
    Method orig = class_getInstanceMethod(cls, origSel);
    Method repl = class_getInstanceMethod(cls, newSel);
    if (!orig || !repl) return;
    if (class_addMethod(cls, origSel, method_getImplementation(repl),
                        method_getTypeEncoding(repl))) {
        class_replaceMethod(cls, newSel, method_getImplementation(orig),
                            method_getTypeEncoding(orig));
    } else {
        method_exchangeImplementations(orig, repl);
    }
}

static void TermiusZhSwizzleClass(Class cls, SEL origSel, SEL newSel) {
    Class meta = object_getClass((id)cls);
    Method orig = class_getClassMethod(cls, origSel);
    Method repl = class_getClassMethod(cls, newSel);
    if (!orig || !repl) return;
    if (class_addMethod(meta, origSel, method_getImplementation(repl),
                        method_getTypeEncoding(repl))) {
        class_replaceMethod(meta, newSel, method_getImplementation(orig),
                            method_getTypeEncoding(orig));
    } else {
        method_exchangeImplementations(orig, repl);
    }
}

// ---- NSBundle: NSLocalizedString / .strings ----
@interface NSBundle (TermiusZh)
- (NSString *)tc_localizedStringForKey:(NSString *)key value:(NSString *)value table:(NSString *)tableName;
@end
@implementation NSBundle (TermiusZh)
- (NSString *)tc_localizedStringForKey:(NSString *)key value:(NSString *)value table:(NSString *)tableName {
    NSString *orig = [self tc_localizedStringForKey:key value:value table:tableName];
    NSString *t = TermiusZhTranslate(orig);
    if (![t isEqualToString:orig]) return t;
    return TermiusZhTranslate(key);
}
@end

// ---- UIKit 文本层 ----
@interface UILabel (TermiusZh)
- (void)tc_setText:(NSString *)text;
- (void)tc_setAttributedText:(NSAttributedString *)text;
@end
@implementation UILabel (TermiusZh)
- (void)tc_setText:(NSString *)text { [self tc_setText:TermiusZhTranslate(text)]; }
- (void)tc_setAttributedText:(NSAttributedString *)text {
    [self tc_setAttributedText:TermiusZhTranslateAttributed(text)];
}
@end

@interface UIButton (TermiusZh)
- (void)tc_setTitle:(NSString *)title forState:(UIControlState)state;
- (void)tc_setAttributedTitle:(NSAttributedString *)title forState:(UIControlState)state;
@end
@implementation UIButton (TermiusZh)
- (void)tc_setTitle:(NSString *)title forState:(UIControlState)state {
    [self tc_setTitle:TermiusZhTranslate(title) forState:state];
}
- (void)tc_setAttributedTitle:(NSAttributedString *)title forState:(UIControlState)state {
    [self tc_setAttributedTitle:TermiusZhTranslateAttributed(title) forState:state];
}
@end

@interface UITextField (TermiusZh)
- (void)tc_setPlaceholder:(NSString *)placeholder;
@end
@implementation UITextField (TermiusZh)
- (void)tc_setPlaceholder:(NSString *)placeholder {
    [self tc_setPlaceholder:TermiusZhTranslate(placeholder)];
}
@end

@interface UISearchBar (TermiusZh)
- (void)tc_setPlaceholder:(NSString *)placeholder;
@end
@implementation UISearchBar (TermiusZh)
- (void)tc_setPlaceholder:(NSString *)placeholder {
    [self tc_setPlaceholder:TermiusZhTranslate(placeholder)];
}
@end

@interface UINavigationItem (TermiusZh)
- (void)tc_setTitle:(NSString *)title;
- (void)tc_setPrompt:(NSString *)prompt;
@end
@implementation UINavigationItem (TermiusZh)
- (void)tc_setTitle:(NSString *)title { [self tc_setTitle:TermiusZhTranslate(title)]; }
- (void)tc_setPrompt:(NSString *)prompt { [self tc_setPrompt:TermiusZhTranslate(prompt)]; }
@end

@interface UITabBarItem (TermiusZh)
- (void)tc_setTitle:(NSString *)title;
@end
@implementation UITabBarItem (TermiusZh)
- (void)tc_setTitle:(NSString *)title { [self tc_setTitle:TermiusZhTranslate(title)]; }
@end

@interface UIBarButtonItem (TermiusZh)
- (void)tc_setTitle:(NSString *)title;
@end
@implementation UIBarButtonItem (TermiusZh)
- (void)tc_setTitle:(NSString *)title { [self tc_setTitle:TermiusZhTranslate(title)]; }
@end

@interface UISegmentedControl (TermiusZh)
- (void)tc_setTitle:(NSString *)title forSegmentAtIndex:(NSUInteger)segment;
@end
@implementation UISegmentedControl (TermiusZh)
- (void)tc_setTitle:(NSString *)title forSegmentAtIndex:(NSUInteger)segment {
    [self tc_setTitle:TermiusZhTranslate(title) forSegmentAtIndex:segment];
}
@end

@interface UIAlertController (TermiusZh)
- (void)tc_setTitle:(NSString *)title;
- (void)tc_setMessage:(NSString *)message;
@end
@implementation UIAlertController (TermiusZh)
- (void)tc_setTitle:(NSString *)title { [self tc_setTitle:TermiusZhTranslate(title)]; }
- (void)tc_setMessage:(NSString *)message { [self tc_setMessage:TermiusZhTranslate(message)]; }
@end

@interface UIAlertAction (TermiusZh)
+ (instancetype)tc_actionWithTitle:(NSString *)title style:(UIAlertActionStyle)style handler:(void (^)(UIAlertAction *action))handler;
@end
@implementation UIAlertAction (TermiusZh)
+ (instancetype)tc_actionWithTitle:(NSString *)title style:(UIAlertActionStyle)style handler:(void (^)(UIAlertAction *action))handler {
    return [self tc_actionWithTitle:TermiusZhTranslate(title) style:style handler:handler];
}
@end

// ---- SwiftUI / UIFoundation 文字渲染层 ----
// Termius 8.x 大量界面由 SwiftUI 绘制，文字最终走
// -[NSCoreTypesetter _stringDrawingCoreTextEngineWithOriginalString:rect:padding:graphicsContext:forceClipping:attributes:stringDrawingOptions:drawingContext:stringDrawingInterface:]
// 在进入排版前替换 originalString，可同时影响测量与绘制，避免文字截断/错位。
typedef CGRect (*TermiusTypesetIMP)(id, SEL, id, CGRect, double, id, BOOL, id, long long, id, void *);
static TermiusTypesetIMP gTermiusOrigTypeset = NULL;

static CGRect TermiusTypesetHook(id self, SEL _cmd, id originalString, CGRect rect,
                                 double padding, id graphicsContext, BOOL forceClipping,
                                 id attributes, long long stringDrawingOptions,
                                 id drawingContext, void *stringDrawingInterface) {
    id replaced = originalString;
    @try {
        replaced = TermiusZhTranslateAnyString(originalString);
    } @catch (__unused NSException *e) {}
    return gTermiusOrigTypeset(self, _cmd, replaced, rect, padding, graphicsContext,
                               forceClipping, attributes, stringDrawingOptions,
                               drawingContext, stringDrawingInterface);
}

static void TermiusZhInstallTypesetterHook(void) {
    if (gTermiusOrigTypeset) return;
    Class cls = objc_getClass("NSCoreTypesetter");
    if (!cls) return;
    SEL sel = NSSelectorFromString(@"_stringDrawingCoreTextEngineWithOriginalString:rect:padding:graphicsContext:forceClipping:attributes:stringDrawingOptions:drawingContext:stringDrawingInterface:");
    Method m = class_getInstanceMethod(cls, sel);
    if (!m) return;
    gTermiusOrigTypeset = (TermiusTypesetIMP)method_getImplementation(m);
    method_setImplementation(m, (IMP)TermiusTypesetHook);
    NSLog(@"[TermiusZh] NSCoreTypesetter hook installed");
}

// ---- 已创建视图刷新 ----
static void TermiusZhRefreshView(UIView *v) {
    if ([v isKindOfClass:[UILabel class]]) {
        UILabel *l = (UILabel *)v;
        if (l.text) [l setText:l.text];
        else if (l.attributedText) [l setAttributedText:l.attributedText];
    } else if ([v isKindOfClass:[UIButton class]]) {
        UIButton *b = (UIButton *)v;
        for (NSNumber *st in @[@(UIControlStateNormal), @(UIControlStateHighlighted),
                               @(UIControlStateDisabled), @(UIControlStateSelected)]) {
            NSString *t = [b titleForState:(UIControlState)st.unsignedIntegerValue];
            if (t) [b setTitle:t forState:(UIControlState)st.unsignedIntegerValue];
        }
    } else if ([v isKindOfClass:[UINavigationBar class]]) {
        for (UINavigationItem *item in ((UINavigationBar *)v).items) {
            if (item.title) [item setTitle:item.title];
        }
    }
    for (UIView *sub in v.subviews) TermiusZhRefreshView(sub);
}

static void TermiusZhRefreshAll(void) {
    for (UIWindow *w in [UIApplication sharedApplication].windows) {
        TermiusZhRefreshView(w);
    }
}

__attribute__((constructor))
static void TermiusZhInit(void) {
    NSMutableDictionary *d = [NSMutableDictionary dictionaryWithCapacity:kTermiusZhPairCount];
    for (unsigned long i = 0; i < kTermiusZhPairCount; i++) {
        NSString *en = [NSString stringWithUTF8String:kTermiusZhPairs[i].en];
        NSString *zh = [NSString stringWithUTF8String:kTermiusZhPairs[i].zh];
        if (en && zh) d[en] = zh;
    }
    gTermiusZhDict = [d copy];

    TermiusZhSwizzle([NSBundle class], @selector(localizedStringForKey:value:table:),
                     @selector(tc_localizedStringForKey:value:table:));
    TermiusZhSwizzle([UILabel class], @selector(setText:), @selector(tc_setText:));
    TermiusZhSwizzle([UILabel class], @selector(setAttributedText:), @selector(tc_setAttributedText:));
    TermiusZhSwizzle([UIButton class], @selector(setTitle:forState:), @selector(tc_setTitle:forState:));
    TermiusZhSwizzle([UIButton class], @selector(setAttributedTitle:forState:), @selector(tc_setAttributedTitle:forState:));
    TermiusZhSwizzle([UITextField class], @selector(setPlaceholder:), @selector(tc_setPlaceholder:));
    TermiusZhSwizzle([UISearchBar class], @selector(setPlaceholder:), @selector(tc_setPlaceholder:));
    TermiusZhSwizzle([UINavigationItem class], @selector(setTitle:), @selector(tc_setTitle:));
    TermiusZhSwizzle([UINavigationItem class], @selector(setPrompt:), @selector(tc_setPrompt:));
    TermiusZhSwizzle([UITabBarItem class], @selector(setTitle:), @selector(tc_setTitle:));
    TermiusZhSwizzle([UIBarButtonItem class], @selector(setTitle:), @selector(tc_setTitle:));
    TermiusZhSwizzle([UISegmentedControl class], @selector(setTitle:forSegmentAtIndex:), @selector(tc_setTitle:forSegmentAtIndex:));
    TermiusZhSwizzle([UIAlertController class], @selector(setTitle:), @selector(tc_setTitle:));
    TermiusZhSwizzle([UIAlertController class], @selector(setMessage:), @selector(tc_setMessage:));
    TermiusZhSwizzleClass([UIAlertAction class], @selector(actionWithTitle:style:handler:),
                          @selector(tc_actionWithTitle:style:handler:));

    TermiusZhInstallTypesetterHook();
    if (!gTermiusOrigTypeset) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ TermiusZhInstallTypesetterHook(); });
    }

    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
        object:nil queue:[NSOperationQueue mainQueue]
        usingBlock:^(NSNotification *note) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                TermiusZhInstallTypesetterHook();
                TermiusZhRefreshAll();
            });
        }];
    NSLog(@"[TermiusZh] loaded, %lu phrases", (unsigned long)kTermiusZhPairCount);
}
