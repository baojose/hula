//
//  ChatViewController.swift
//  Hula
//
//  Created by Juan Searle FC on 25/08/2017.
//  Copyright © 2017 star. All rights reserved.
//

import UIKit

class ChatViewController: UIViewController {
    @IBOutlet weak var chatTextField: UITextField!

    @IBOutlet weak var chatTableView: UITableView!
    @IBOutlet weak var sendButton: UIButton!
    
    @IBOutlet weak var chatTextFrame: UIView!
    var chat:[NSDictionary] = [];
    var trade_id:String = "";
    
    var sortedChat:NSMutableDictionary = [:]
    var sectionKeys:[String] = []
    
    var keyboardHeight:CGFloat = 150
    var timer: Timer!

    static let maxChatMessageLength = 300

    /// Returns a sendable message, or nil when over the limit (do not silently truncate).
    class func validatedChatMessage(_ text: String?) -> String? {
        let tx = (text ?? "").trimmingCharacters(in: CharacterSet.whitespacesAndNewlines)
        guard tx.count > 0 else {
            return nil
        }
        if tx.count > maxChatMessageLength {
            return nil
        }
        return tx
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()

        // Do any additional setup after loading the view.
        self.updateData(forze: true)
        //print(sortedChat)
        
        self.applyChatComposerFrame(phase: .didLoad)
        
        let orientation = ChatViewController.chatOrientationObserver(phase: .didLoad)
        if orientation.addsObserver {
            NotificationCenter.default.addObserver(self, selector: orientation.selector, name: orientation.notificationName, object: orientation.object)
        }
        if orientation.removesObserver {
            NotificationCenter.default.removeObserver(self, name: orientation.notificationName, object: orientation.removeObject)
        }
        if orientation.setsAllowRotation, let enabled = orientation.allowRotation {
            let appDelegate = UIApplication.shared.delegate as! AppDelegate
            appDelegate.allowRotation = enabled
        }
        
        let refreshTimer = ChatViewController.chatRefreshTimer(phase: .didLoad)
        if refreshTimer.schedules, let interval = refreshTimer.interval {
            timer = Timer.scheduledTimer(timeInterval: interval, target: self, selector: refreshTimer.selector, userInfo: refreshTimer.userInfo, repeats: refreshTimer.repeats)
        }
        let screenAnalytics = ChatViewController.chatAppearAnalytics(phase: .didLoad)
        if screenAnalytics.recordsAnalytics, let pageName = screenAnalytics.pageName {
            HLDataManager.sharedInstance.ga(pageName)
        }
    }

    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        // Dispose of any resources that can be recreated.
    }
    
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        self.applyChatComposerFrame(phase: .willAppear)
        let keyboardObserver = ChatViewController.chatKeyboardObserver(window: self.view.window)
        NotificationCenter.default.addObserver(self, selector: keyboardObserver.selector, name: keyboardObserver.notificationName, object: keyboardObserver.addObject)
        
        let orientation = ChatViewController.chatOrientationObserver(phase: .willAppear)
        if orientation.addsObserver {
            NotificationCenter.default.addObserver(self, selector: orientation.selector, name: orientation.notificationName, object: orientation.object)
        }
        if orientation.removesObserver {
            NotificationCenter.default.removeObserver(self, name: orientation.notificationName, object: orientation.removeObject)
        }
        if orientation.setsAllowRotation, let enabled = orientation.allowRotation {
            let appDelegate = UIApplication.shared.delegate as! AppDelegate
            appDelegate.allowRotation = enabled
        }

        let refreshTimer = ChatViewController.chatRefreshTimer(phase: .willAppear)
        if refreshTimer.invalidatesExisting {
            timer.invalidate()
        }
        if refreshTimer.schedules, let interval = refreshTimer.interval {
            timer = Timer.scheduledTimer(timeInterval: interval, target: self, selector: refreshTimer.selector, userInfo: refreshTimer.userInfo, repeats: refreshTimer.repeats)
        }
        let screenAnalytics = ChatViewController.chatAppearAnalytics(phase: .willAppear)
        if screenAnalytics.recordsAnalytics, let pageName = screenAnalytics.pageName {
            HLDataManager.sharedInstance.ga(pageName)
        }
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        self.applyChatComposerFrame(phase: .willDisappear)
        let keyboardObserver = ChatViewController.chatKeyboardObserver(window: self.view.window)
        NotificationCenter.default.removeObserver(self, name: keyboardObserver.notificationName, object: keyboardObserver.removeObject)
        
        let orientation = ChatViewController.chatOrientationObserver(phase: .willDisappear)
        if orientation.addsObserver {
            NotificationCenter.default.addObserver(self, selector: orientation.selector, name: orientation.notificationName, object: orientation.object)
        }
        if orientation.removesObserver {
            NotificationCenter.default.removeObserver(self, name: orientation.notificationName, object: orientation.removeObject)
        }
        if orientation.setsAllowRotation, let enabled = orientation.allowRotation {
            let appDelegate = UIApplication.shared.delegate as! AppDelegate
            appDelegate.allowRotation = enabled
        }
        
        let refreshTimer = ChatViewController.chatRefreshTimer(phase: .willDisappear)
        if refreshTimer.invalidatesExisting {
            timer.invalidate()
        }
        if refreshTimer.schedules, let interval = refreshTimer.interval {
            timer = Timer.scheduledTimer(timeInterval: interval, target: self, selector: refreshTimer.selector, userInfo: refreshTimer.userInfo, repeats: refreshTimer.repeats)
        }
        let screenAnalytics = ChatViewController.chatAppearAnalytics(phase: .willDisappear)
        if screenAnalytics.recordsAnalytics, let pageName = screenAnalytics.pageName {
            HLDataManager.sharedInstance.ga(pageName)
        }
    }

    /// Paints `chatTextFrame` and installs the dismiss tap only when
    /// `chatComposerFrame` says to. Load does. Appear and disappear do not,
    /// so a second visit does not stack another recognizer.
    func applyChatComposerFrame(phase: ChatComposerFramePhase) {
        let composer = ChatViewController.chatComposerFrame(phase: phase)
        if composer.appliesChrome,
            let radius = composer.cornerRadius,
            let borderColor = composer.borderColor,
            let masks = composer.masksToBounds,
            let width = composer.borderWidth {
            chatTextFrame.layer.cornerRadius = radius
            chatTextFrame.layer.borderColor = borderColor.cgColor
            chatTextFrame.layer.masksToBounds = masks
            chatTextFrame.layer.borderWidth = width
        }
        if composer.addsTapRecognizer {
            let tapper = UITapGestureRecognizer(target: self, action: composer.tapSelector)
            if composer.customizesTapCount, let taps = composer.numberOfTapsRequired {
                tapper.numberOfTapsRequired = taps
            }
            view.addGestureRecognizer(tapper)
        }
    }

    /*
    // MARK: - Navigation

    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        // Get the new view controller using segue.destinationViewController.
        // Pass the selected object to the new view controller.
    }
    */

    /// Chat POST body. `&`/`=`/`+` in the message must not split the form.
    class func chatPostString(message: String) -> String {
        return "message=" + CommonUtils.formEncodedValue(message)
    }

    /// Chat load/send path. Empty trade_id must not hit `trades//chat`.
    /// Reserved characters in the id must not invent extra path or query parts.
    static func chatRequestURL(apiBase: String, tradeId: String) -> String? {
        return CommonUtils.tradeResourceURL(apiBase: apiBase, tradeId: tradeId, extra: ["chat"])
    }

    /// Chat poll replacement. `refreshChat` replaces `self.chat` only when
    /// `chatRequestURL` is non-nil, the request is ok, and
    /// `json as? [NSDictionary]` succeeds, then calls `updateData`. A nil
    /// URL, a failed request, nil, `NSNull`, a dictionary, a string, a
    /// number, a bool, or a non-dictionary array keeps the seed from
    /// `chatConfiguration`, including a present message array and a missing
    /// `chat` that was seeded as `[]`. An empty dictionary array does
    /// replace the seed. Do not unwrap `json!`. The `print(json!)` in
    /// `refreshChat` stays inside a comment. A blank `trade_id` (`""`,
    /// `" "`, `"   "`, `"\n"`, `"\t"`) still makes `chatRequestURL` nil, so
    /// this refresh does not GET and does not replace. `tradeId` is echoed
    /// raw. Do not trim it. `" bike "` is not `"bike"`. `"a&b"` is not
    /// `"a%26b"`. `"P1"` is not `"p1"`. `" "` is not `""` and is not `"\n"`.
    /// Encoding stays in `chatRequestURL`. Do not change
    /// `tradeResourceURL`. Do not fold this into `chatSegueBadgeHide`. Do
    /// not filter dates here. `updateData` still skips a message whose date
    /// is not a string section key, and that filter stays there.
    /// `filtersDates` stays false. `clearsTextField` stays false. The send
    /// clear lives in `chatSendClear` and must not be folded into this
    /// helper. Do not change `manageCheckMarks`. Do not enable
    /// `waitingTurnEnabled`.
    class func chatRefreshReplacement(
        apiBase: String,
        tradeId: String,
        seededChat: [NSDictionary],
        httpOk: Bool,
        json: Any?
    ) -> ChatRefreshReplacement {
        let requestURL = chatRequestURL(apiBase: apiBase, tradeId: tradeId)
        let requestsChat = requestURL != nil
        var chat = seededChat
        var replacesChat = false
        if requestsChat && httpOk {
            if let dictionary = json as? [NSDictionary] {
                chat = dictionary
                replacesChat = true
            }
        }
        return ChatRefreshReplacement(
            tradeId: tradeId,
            requestsChat: requestsChat,
            requestURL: requestURL,
            replacesChat: replacesChat,
            chat: chat,
            updatesData: replacesChat,
            filtersDates: false,
            clearsTextField: false,
            unwrapsJSON: false
        )
    }

    /// Poll apply schedule. `refreshChat` assigns `self.chat` and calls
    /// `updateData(forze:)` only inside `DispatchQueue.main.async`, and only
    /// when `chatRefreshReplacement.replacesChat` is true. `forze` is
    /// forwarded. It is not hardcoded to `true`. Send passes `true` through
    /// `chatSendCallbackSchedule.refreshForze` when that schedule clears.
    /// This helper does not read that flag. A failed poll, nil, `NSNull`, a
    /// dictionary, a string, a number, a bool, or a non-dictionary array
    /// does not hop and does not replace. An empty dictionary array does
    /// replace and does hop. The returned `chat` is the replacement, or the
    /// seed when the body does not apply. A second call does not append.
    /// The orientation dismiss stays outside this hop.
    /// `shouldAutoDismissForOrientation` stays false. This helper does not
    /// read orientation. Do not fold `chatSendCallbackSchedule` into the
    /// poll. Do not clear the composer. Do not reload trades. Do not filter
    /// dates. Do not unwrap `json`. Do not trim `tradeId`. `" bike "` is not
    /// `"bike"`. `"a&b"` is not `"a%26b"`. `"P1"` is not `"p1"`. Encoding
    /// stays in `chatRequestURL`. Do not call `refreshChat` from tests. Do
    /// not start a live HTTP request.
    class func chatRefreshApplySchedule(
        apiBase: String,
        tradeId: String,
        seededChat: [NSDictionary],
        httpOk: Bool,
        json: Any?,
        forze: Bool
    ) -> ChatRefreshApplySchedule {
        let replacement = chatRefreshReplacement(
            apiBase: apiBase,
            tradeId: tradeId,
            seededChat: seededChat,
            httpOk: httpOk,
            json: json
        )
        let hops = replacement.replacesChat
        return ChatRefreshApplySchedule(
            tradeId: replacement.tradeId,
            requestsChat: replacement.requestsChat,
            requestURL: replacement.requestURL,
            replacesChat: replacement.replacesChat,
            chat: replacement.chat,
            updatesData: hops,
            hopsReplaceToMain: hops,
            replacesOnMain: hops,
            updatesOnMain: hops,
            forze: forze,
            updateForze: forze,
            hardcodesForze: false,
            appliesForze: hops,
            readsRefreshForze: false,
            foldsSendIntoPoll: false,
            clearsTextField: false,
            posts: false,
            reloadsTrades: false,
            dismissesChat: false,
            hopsDismissIntoReplace: false,
            readsOrientation: false,
            filtersDates: false,
            unwrapsJSON: false,
            usesIdentifiersMatch: false,
            trimsTradeId: false,
            resignsComposer: false,
            createsFreshTextField: false,
            readsUserInfo: false,
            storesHeight: false,
            usesChatTextFieldOutlet: false,
            schedulesTimer: false,
            loadsAvatar: false,
            changesChatScroll: false,
            changesComposerFrame: false,
            pageName: nil,
            invokesEndEditing: false,
            stacksReplace: false
        )
    }

    /// Send callback. After `validatedChatMessage` and `chatRequestURL` both
    /// succeed, the composer clears and `refreshChat(forze: true)` runs only
    /// when `httpOk` and `json as? NSDictionary` succeed. An empty dictionary
    /// still clears. A failed request, nil, `NSNull`, a dictionary array
    /// (including one `chatRefreshReplacement` would apply), a string array,
    /// a string, a number, or a bool keeps the draft. Do not unwrap `json`.
    /// Do not fold this clear into `chatRefreshReplacement`. `replacesChat`
    /// stays false. `filtersDates` stays false. A blank `trade_id` (`""`,
    /// `" "`, `"   "`, `"\n"`, `"\t"`) still makes `chatRequestURL` nil, so
    /// this send does not POST and does not clear. `tradeId` is echoed raw.
    /// Do not trim it. `" bike "` is not `"bike"`. `"a&b"` is not `"a%26b"`.
    /// `"P1"` is not `"p1"`. Encoding stays in `chatRequestURL`. The
    /// untrimmed draft longer than 300 characters still shows the length
    /// alert and does not POST, even when trimming would fit. Do not trim
    /// before that count. `validatedChatMessage` still trims and rejects
    /// blank text before the request. Do not reimplement that trim here.
    /// Do not change `chatPostString`. The refresh after a clear stays a
    /// separate `refreshChat` call. `getTrades` still runs for every POST
    /// callback, including when the draft stays. That reload lives in
    /// `chatSendTradeReload` and is not this helper. Do not fold the reload
    /// into `clearsTextField`. Do not dismiss the chat from this helper.
    class func chatSendClear(
        apiBase: String,
        tradeId: String,
        draft: String?,
        httpOk: Bool,
        json: Any?
    ) -> ChatSendClear {
        let draftText = draft ?? ""
        let showsLengthAlert = draftText.characters.count > maxChatMessageLength
        let message = showsLengthAlert ? nil : validatedChatMessage(draftText)
        let requestURL = chatRequestURL(apiBase: apiBase, tradeId: tradeId)
        let posts = (message != nil) && (requestURL != nil)
        var postString: String? = nil
        if posts, let message = message {
            postString = chatPostString(message: message)
        }
        let clearsTextField = posts && httpOk && ((json as? NSDictionary) != nil)
        return ChatSendClear(
            tradeId: tradeId,
            draft: draftText,
            message: message,
            showsLengthAlert: showsLengthAlert,
            posts: posts,
            requestURL: requestURL,
            postString: postString,
            clearsTextField: clearsTextField,
            refreshesChat: clearsTextField,
            keptDraft: clearsTextField ? "" : draftText,
            replacesChat: false,
            filtersDates: false,
            unwrapsJSON: false
        )
    }

    /// Trade reload after a chat POST. `sendChatTextAction` calls
    /// `getTrades` for every callback once a post was issued, including when
    /// the composer stays (failed request, nil, `NSNull`, a dictionary
    /// array, a string array, a string, a number, or a bool). It does not
    /// run when the send never posts: a blank trade id (`""`, `" "`,
    /// `"   "`, `"\n"`, `"\t"`), a blank or whitespace draft, or an
    /// untrimmed draft longer than 300 characters. `reloadsTrades` follows
    /// `posts`, not `clearsTextField`. Do not fold this reload into
    /// `chatSendClear`. Do not dismiss the chat from this helper.
    /// `dismissesChat` stays false. `refreshesChat` stays false; the clear
    /// path still refreshes through `chatSendClear`. `replacesChat` stays
    /// false. Do not filter dates. Do not unwrap `json`. `chatCloseDismiss`
    /// still reloads trades and then dismisses without a dictionary check.
    /// Do not fold that dismiss into this helper. Do not trim `tradeId`.
    /// `" bike "` is not `"bike"`. `"a&b"` is not `"a%26b"`. `"P1"` is not
    /// `"p1"`. Encoding stays in `chatRequestURL` and `chatPostString`.
    class func chatSendTradeReload(
        apiBase: String,
        tradeId: String,
        draft: String?,
        httpOk: Bool,
        json: Any?
    ) -> ChatSendTradeReload {
        let send = chatSendClear(
            apiBase: apiBase,
            tradeId: tradeId,
            draft: draft,
            httpOk: httpOk,
            json: json
        )
        return ChatSendTradeReload(
            tradeId: send.tradeId,
            draft: send.draft,
            showsLengthAlert: send.showsLengthAlert,
            posts: send.posts,
            requestURL: send.requestURL,
            clearsTextField: send.clearsTextField,
            reloadsTrades: send.posts,
            keptDraft: send.keptDraft,
            dismissesChat: false,
            refreshesChat: false,
            replacesChat: false,
            filtersDates: false,
            unwrapsJSON: false
        )
    }

    /// When `sendChatTextAction` clears, hops to the main queue, and reloads
    /// trades. Preflight is `chatSendClear` with `httpOk: false` and
    /// `json: nil`. This phase ignores any other status or body, so a
    /// dictionary and `httpOk` true still do not clear, do not hop, and do
    /// not reload. A length alert (`characters.count > 300`, with no trim
    /// before that count) returns before the POST. A blank trade id, a
    /// blank draft, and 300 spaces also return before the POST. None of
    /// those reload. `reloadsTrades` stays false on preflight even when
    /// `posts` is true. `chatSendTradeReload` would already report
    /// `reloadsTrades == posts`. Do not fold that reload into preflight.
    /// The callback runs only after a post. The composer is cleared and
    /// `refreshChat(forze: true)` runs only inside `DispatchQueue.main`,
    /// and only when `clearsTextField` is true. The call site does not
    /// read `refreshesChat`. `chatSendTradeReload` stays outside that hop.
    /// Its `reloadsTrades` stays `posts`, including when the draft stays.
    /// Its `refreshesChat` stays false. `dismissesChat` stays false. Do
    /// not fold the reload into the clear. Do not call
    /// `sendChatTextAction` from tests. Do not start a live HTTP request.
    class func chatSendCallbackSchedule(
        apiBase: String,
        tradeId: String,
        draft: String?,
        httpOk: Bool,
        json: Any?,
        phase: ChatSendSchedulePhase
    ) -> ChatSendCallbackSchedule {
        let isPreflight: Bool
        let evaluatedOk: Bool
        let evaluatedJSON: Any?
        let phaseName: String
        switch phase {
        case .preflight:
            isPreflight = true
            evaluatedOk = false
            evaluatedJSON = nil
            phaseName = "preflight"
        case .callback:
            isPreflight = false
            evaluatedOk = httpOk
            evaluatedJSON = json
            phaseName = "callback"
        }
        let send = chatSendClear(
            apiBase: apiBase,
            tradeId: tradeId,
            draft: draft,
            httpOk: evaluatedOk,
            json: evaluatedJSON
        )
        let reload = chatSendTradeReload(
            apiBase: apiBase,
            tradeId: tradeId,
            draft: draft,
            httpOk: evaluatedOk,
            json: evaluatedJSON
        )
        let entered = !isPreflight && send.posts
        let hopsClear = entered && send.clearsTextField
        let reloads = entered && reload.reloadsTrades
        return ChatSendCallbackSchedule(
            phaseName: phaseName,
            isPreflight: isPreflight,
            isCallback: !isPreflight,
            tradeId: send.tradeId,
            draft: send.draft,
            message: send.message,
            showsLengthAlert: send.showsLengthAlert,
            posts: send.posts,
            requestURL: send.requestURL,
            postString: send.postString,
            returnsBeforePost: !send.posts,
            entersCallback: entered,
            forcesPreflightHTTPFailure: isPreflight,
            forcesPreflightNilJSON: isPreflight,
            ignoresPassedHTTPStatus: isPreflight,
            ignoresPassedJSON: isPreflight,
            readsPassedHTTPStatus: !isPreflight,
            readsPassedJSON: !isPreflight,
            clearsTextField: hopsClear,
            readsClearsTextField: entered,
            readsRefreshesChat: false,
            clearRefreshesChat: hopsClear && send.refreshesChat,
            hopsClearToMain: hopsClear,
            clearsOnMain: hopsClear,
            refreshesOnMain: hopsClear,
            refreshForze: hopsClear,
            keptDraft: send.keptDraft,
            reloadOutsideHop: reloads,
            hopsReloadToMain: false,
            reloadsTrades: reloads,
            reloadRefreshesChat: false,
            foldsReloadIntoClear: false,
            dismissesChat: false,
            waitsForReload: false,
            requiresReloadSuccess: false,
            replacesChat: false,
            filtersDates: false,
            unwrapsJSON: false,
            usesIdentifiersMatch: false,
            trimsTradeId: false,
            trimsBeforeLengthCount: false,
            trimsComposer: false,
            resignsComposer: false,
            createsFreshTextField: false,
            readsUserInfo: false,
            storesHeight: false,
            usesChatTextFieldOutlet: false,
            schedulesTimer: false,
            loadsAvatar: false,
            changesChatScroll: false,
            changesComposerFrame: false,
            pageName: nil,
            invokesEndEditing: false,
            stacksClear: false
        )
    }

    /// Close button. `closeChatAction` calls `getTrades` and then dismisses
    /// on the main queue. It does not wait for that callback, and it does
    /// not read `succ`. A blank trade id (`""`, `" "`, `"   "`, `"\n"`,
    /// `"\t"`), a blank or whitespace draft, a nil draft, 300 spaces, and
    /// an untrimmed draft longer than 300 characters still reload and still
    /// dismiss. There is no length alert and no POST. A dictionary, a
    /// dictionary array, a string, a number, a bool, nil, and `NSNull` do
    /// not change that. `httpOk` is ignored. Do not fold this dismiss into
    /// `chatSendTradeReload` (`dismissesChat` stays false there). Do not
    /// skip the reload because the draft is still present or the body is
    /// not an `NSDictionary`. Do not require `validatedChatMessage`. Do not
    /// clear the composer. `keptDraft` stays the raw draft, including
    /// `" hello "`. Do not refresh the thread. Do not replace the polled
    /// chat. Do not filter dates. Do not unwrap `json`. `tradeId` stays
    /// raw. Do not trim it. `" bike "` is not `"bike"`. `"a&b"` is not
    /// `"a%26b"`. `"P1"` is not `"p1"`. This helper does not build
    /// `chatRequestURL`. Encoding stays on the send and poll paths.
    class func chatCloseDismiss(
        tradeId: String,
        draft: String?,
        httpOk: Bool,
        json: Any?
    ) -> ChatCloseDismiss {
        let draftText = draft ?? ""
        // httpOk and json stay in the signature so callers can pass the
        // send callback's status and body. Neither one gates the close.
        return ChatCloseDismiss(
            tradeId: tradeId,
            draft: draftText,
            showsLengthAlert: false,
            posts: false,
            requestURL: nil,
            postString: nil,
            clearsTextField: false,
            reloadsTrades: true,
            keptDraft: draftText,
            dismissesChat: true,
            waitsForReload: false,
            requiresReloadSuccess: false,
            refreshesChat: false,
            replacesChat: false,
            filtersDates: false,
            unwrapsJSON: false
        )
    }

    func refreshChat(forze: Bool){
        //print("refreshing...")
        //print("trade id: \(trade_id)")
        if let queryURL = ChatViewController.chatRequestURL(apiBase: HulaConstants.apiURL, tradeId: trade_id) {
            HLDataManager.sharedInstance.httpGet(urlstr: queryURL, taskCallback: { (ok, json) in
                //print("done")
                //print(ok)
                //print(json!)
                // Replace on the main queue only when the body is an ok
                // dictionary array. Forward forze. Do not hardcode it. Do
                // not clear the composer. Do not reload trades. Do not
                // dismiss from this callback. The orientation check stays
                // outside this hop.
                let apply = ChatViewController.chatRefreshApplySchedule(
                    apiBase: HulaConstants.apiURL,
                    tradeId: self.trade_id,
                    seededChat: self.chat,
                    httpOk: ok,
                    json: json,
                    forze: forze
                )
                if apply.replacesOnMain {
                    DispatchQueue.main.async(execute: {
                        self.chat = apply.chat
                        self.updateData(forze: apply.updateForze)
                    })
                }
            })
        }
        
        
        // Portrait auto-dismiss used to live here and in rotated(). rotated() was disabled;
        // keep the poll path consistent so composing drafts are not wiped by orientation flicker.
        // This check stays outside the poll apply hop.
        if ChatViewController.shouldAutoDismissForOrientation(UIDevice.current.orientation) {
            DispatchQueue.main.async(execute: {
                self.dismiss(animated: true, completion: nil)
            })
        }
        
    }

    /// Chat is landscape-first; do not auto-dismiss on portrait polls (draft loss).
    /// Explicit close remains via `closeChatAction`.
    class func shouldAutoDismissForOrientation(_ orientation: UIDeviceOrientation) -> Bool {
        return false
    }

    /// Section header. Missing HelveticaNeue must not assign a nil font.
    class func sectionHeaderFont() -> UIFont {
        return CatalogFontPolicy.font(named: "HelveticaNeue", size: 12)
    }

    /// Chat row height used `font!`. Nil cell font / non-string messages must not crash the table.
    class func messageRowHeight(width: CGFloat, font: UIFont?, message: Any?) -> CGFloat {
        return LabelMetricsPolicy.layoutHeight(
            width: width,
            font: font,
            text: message as? String,
            extra: 30,
            scale: 1.3
        )
    }

    /// Chat table sections. Reloads that shrink `sectionKeys` must not OOB-crash
    /// `numberOfRows` / `cellForRow` / header title lookups.
    class func sectionKey(_ sectionKeys: [String], section: Int) -> String? {
        guard section >= 0 && section < sectionKeys.count else {
            return nil
        }
        return sectionKeys[section]
    }

    class func comments(in sortedChat: NSDictionary, sectionKeys: [String], section: Int) -> [NSDictionary]? {
        guard let key = sectionKey(sectionKeys, section: section) else {
            return nil
        }
        return sortedChat.object(forKey: key) as? [NSDictionary]
    }

    class func comment(in sortedChat: NSDictionary, sectionKeys: [String], section: Int, row: Int) -> NSDictionary? {
        guard let comments = comments(in: sortedChat, sectionKeys: sectionKeys, section: section),
              row >= 0 && row < comments.count else {
            return nil
        }
        return comments[row]
    }

    /// Header label passed to `relativeDateLabel`. `numericDates` stays true.
    /// Nil and `""` stay empty. A space, newline, or tab is not blank here.
    /// Do not trim. Do not fold section keys into this label.
    class func chatHeaderRelativeLabel(fromISO date: String?) -> String {
        return CommonUtils.sharedInstance.relativeDateLabel(fromISO: date, numericDates: true)
    }

    /// Section header title. Starts from the raw section key. A missing
    /// section becomes `""`. When that section's comments are non-empty,
    /// the date is read from `comments[0]` (the first comment, despite the
    /// local name `lastDate`). A string date whose relative label is
    /// non-empty replaces the title. A missing date, `NSNull`, a number, a
    /// bool, or an empty relative string keeps the raw section key. Do not
    /// trim the key. `" 2026-11-28T10 "` is not `"2026-11-28T10"`. Do not
    /// read the last comment. Do not fold this into `chatCloseDismiss`,
    /// `chatDateSectionKey`, or `relativeDateLabel`. This step does not
    /// dismiss, post, reload trades, filter dates, replace the polled chat,
    /// or unwrap JSON.
    class func chatSectionHeaderTitle(
        sectionKeys: [String],
        section: Int,
        sortedChat: NSDictionary,
        relativeLabel: (String?) -> String
    ) -> ChatSectionHeaderTitle {
        let rawKey = sectionKey(sectionKeys, section: section) ?? ""
        var title = rawKey
        var dateText: String? = nil
        var commentCount = 0
        var usesRelativeDate = false
        var readFirstComment = false
        if let rows = comments(in: sortedChat, sectionKeys: sectionKeys, section: section), rows.count > 0 {
            commentCount = rows.count
            readFirstComment = true
            if let text = rows[0].object(forKey: "date") as? String {
                dateText = text
            }
            let relative = relativeLabel(dateText)
            if relative.characters.count > 0 {
                title = relative
                usesRelativeDate = true
            }
        }
        return ChatSectionHeaderTitle(
            sectionKey: rawKey,
            title: title,
            dateText: dateText,
            commentCount: commentCount,
            usesRelativeDate: usesRelativeDate,
            readFirstComment: readFirstComment,
            readsLastComment: false,
            trimsKey: false,
            dismissesChat: false,
            posts: false,
            reloadsTrades: false,
            filtersDates: false,
            replacesChat: false,
            unwrapsJSON: false
        )
    }

    /// Hour buckets for `updateData`. Walks `chat` in order. A date must be
    /// a `String` and `chatDateSectionKey` must be non-nil, or the message
    /// is skipped. The key is that raw prefix. Do not trim first.
    /// `" 2026-11-28T10:02:00.000Z "` becomes `" 2026-11-28T1"`, which is
    /// not `"2026-11-28T10"`. The same prefix appends to the existing
    /// bucket and does not append `sectionKeys` again. Keys stay in
    /// first-seen order, not sorted. Do not use the last message's date
    /// as the section key. Do not replace the key with
    /// `chatSectionHeaderTitle`. Do not fold this into
    /// `chatSectionHeaderTitle`, `chatHeaderRelativeLabel`, or
    /// `chatCloseDismiss`. This step does not dismiss, post, reload
    /// trades, filter dates, replace the polled chat, or unwrap JSON.
    class func chatHourSections(chat: [NSDictionary]) -> ChatHourSections {
        var sectionKeys: [String] = []
        let sortedChat = NSMutableDictionary()
        var skippedCount = 0
        var appendedToExisting = false
        for message in chat {
            if let date = message.object(forKey: "date") as? String,
                let dateExtract = CommonUtils.chatDateSectionKey(date) {
                if var exists = sortedChat.object(forKey: dateExtract) as? [NSDictionary] {
                    exists.append(message)
                    sortedChat.setValue(exists, forKey: dateExtract)
                    appendedToExisting = true
                } else {
                    sortedChat.setValue([message], forKey: dateExtract)
                    sectionKeys.append(dateExtract)
                }
            } else {
                skippedCount += 1
            }
        }
        return ChatHourSections(
            sectionKeys: sectionKeys,
            sortedChat: sortedChat,
            skippedCount: skippedCount,
            appendedToExisting: appendedToExisting,
            readsLastMessageDate: false,
            trimsDate: false,
            sortsKeys: false,
            usesHeaderTitle: false,
            dismissesChat: false,
            posts: false,
            reloadsTrades: false,
            filtersDates: false,
            replacesChat: false,
            unwrapsJSON: false
        )
    }

    /// Scroll after `updateData` replaces sections from `chatHourSections`
    /// and reloads. Scroll when the section count changes, the sorted-chat
    /// hash changes, or `forze` is true. Any one of those is enough. A
    /// shrink counts. Equal counts and equal hashes do not scroll unless
    /// `forze` is true. `viewDidLoad` passes `forze: true`, so load always
    /// scrolls. The scroll restores the saved content offset with
    /// `animated: false`, then sets x `0` and
    /// `y = contentHeight - frameHeight` with `animated: true`. Do not
    /// clamp that y. Do not reuse the saved x. Do not skip the reload when
    /// nothing scrolls. Do not regroup here. Do not fold this into
    /// `chatComposerFrame`. That helper keeps `changesChatScroll` false.
    /// Do not trim. `identifiersMatch(nil, "")` stays true and must not
    /// decide the scroll.
    class func chatDataScroll(
        previousSectionCount: Int,
        previousHash: Int,
        nextSectionCount: Int,
        nextHash: Int,
        forze: Bool,
        savedOffset: CGPoint,
        contentHeight: CGFloat,
        frameHeight: CGFloat
    ) -> ChatDataScroll {
        let sectionChanged = previousSectionCount != nextSectionCount
        let hashChanged = previousHash != nextHash
        let scrolls = sectionChanged || hashChanged || forze
        let bottomY = contentHeight - frameHeight
        var restored: CGPoint? = nil
        var restoredX: CGFloat? = nil
        var restoredY: CGFloat? = nil
        var bottom: CGPoint? = nil
        var bottomX: CGFloat? = nil
        var bottomYValue: CGFloat? = nil
        var restoreAnimated: Bool? = nil
        var bottomAnimated: Bool? = nil
        if scrolls {
            restored = savedOffset
            restoredX = savedOffset.x
            restoredY = savedOffset.y
            bottom = CGPoint(x: 0, y: bottomY)
            bottomX = CGFloat(0)
            bottomYValue = bottomY
            restoreAnimated = false
            bottomAnimated = true
        }
        return ChatDataScroll(
            scrolls: scrolls,
            scrollsBecauseSectionCount: sectionChanged,
            scrollsBecauseHash: hashChanged,
            scrollsBecauseForze: forze,
            requiresEveryReason: false,
            ignoresShrink: false,
            clampsSectionCount: false,
            reloadsTable: true,
            skipsReload: false,
            replacesFromHourSections: true,
            groupsHours: false,
            readsChat: false,
            readsContentOffset: true,
            readsContentSize: scrolls,
            readsTable: false,
            restoresSavedOffset: scrolls,
            setsBottomOffset: scrolls,
            restoreAnimated: restoreAnimated,
            bottomAnimated: bottomAnimated,
            restoresBeforeBottom: scrolls,
            bottomBeforeRestore: false,
            savedOffset: restored,
            savedOffsetX: restoredX,
            savedOffsetY: restoredY,
            bottomOffset: bottom,
            bottomX: bottomX,
            bottomY: bottomYValue,
            usesZeroBottomX: scrolls,
            usesSavedXForBottom: false,
            usesSavedYForBottom: false,
            clampsBottomY: false,
            roundsBottomY: false,
            stacksScroll: false,
            invokesScroll: false,
            usesMainQueue: scrolls,
            usesBackgroundQueue: false,
            changesComposerFrame: false,
            appliesComposerFrame: false,
            addsComposerTap: false,
            observesOrientation: false,
            changesAllowRotation: false,
            recordsAnalytics: false,
            pageName: nil,
            schedulesTimer: false,
            invalidatesTimer: false,
            readsKeyboardHeight: false,
            changesKeyboardLift: false,
            changesHeaderChrome: false,
            changesRowHeight: false,
            changesCellChrome: false,
            usesHeaderTitle: false,
            trimsMessage: false,
            trimsSectionKey: false,
            usesIdentifiersMatch: false,
            dismissesChat: false,
            posts: false,
            reloadsTrades: false,
            filtersDates: false,
            replacesChat: false,
            unwrapsJSON: false,
            readsTradeId: false,
            trimsTradeId: false,
            readsText: false,
            invokesEndEditing: false,
            readsWindow: false
        )
    }

    /// Scroll apply schedule for `updateData`. `chatTableView.reloadData()`
    /// stays outside the hop. `reloadsOutsideHop` stays true even when
    /// nothing scrolls, and `hopsReloadToMain` stays false. The saved offset
    /// and the bottom offset run only inside `DispatchQueue.main.async`,
    /// and only when `chatDataScroll.scrolls` is true. Any one of a section
    /// count change, a hash change, or `forze` is enough. Equal counts and
    /// equal hashes with `forze` false do not hop. A shrink still hops.
    /// Restore uses the saved offset with `animated` false, then the bottom
    /// point uses x `0` and `y = contentHeight - frameHeight` with
    /// `animated` true. Do not clamp that y. Do not round `60.25`. Do not
    /// change the `chatDataScroll` decision rules. Do not fold
    /// `chatRefreshApplySchedule` into this helper. A dictionary array that
    /// replaces the polled thread does not decide this hop.
    /// `foldsRefreshIntoScroll` and `readsRefreshApply` stay false. Do not
    /// move `reloadData` into the hop. Do not call `updateData` from tests.
    /// Do not load the chat table. `identifiersMatch(nil, "")` stays true
    /// and must not hop a quiet refresh.
    class func chatDataScrollApplySchedule(
        previousSectionCount: Int,
        previousHash: Int,
        nextSectionCount: Int,
        nextHash: Int,
        forze: Bool,
        savedOffset: CGPoint,
        contentHeight: CGFloat,
        frameHeight: CGFloat
    ) -> ChatDataScrollApplySchedule {
        let scroll = chatDataScroll(
            previousSectionCount: previousSectionCount,
            previousHash: previousHash,
            nextSectionCount: nextSectionCount,
            nextHash: nextHash,
            forze: forze,
            savedOffset: savedOffset,
            contentHeight: contentHeight,
            frameHeight: frameHeight
        )
        let hops = scroll.scrolls
        return ChatDataScrollApplySchedule(
            scrolls: hops,
            hopsScrollToMain: hops,
            scrollsOnMain: hops,
            restoresOnMain: hops && scroll.restoresSavedOffset,
            setsBottomOnMain: hops && scroll.setsBottomOffset,
            reloadsOutsideHop: true,
            hopsReloadToMain: false,
            reloadsOnMain: false,
            reloadsTable: true,
            skipsReload: false,
            scrollsBecauseSectionCount: scroll.scrollsBecauseSectionCount,
            scrollsBecauseHash: scroll.scrollsBecauseHash,
            scrollsBecauseForze: scroll.scrollsBecauseForze,
            requiresEveryReason: false,
            ignoresShrink: false,
            clampsSectionCount: false,
            forze: forze,
            hardcodesForze: false,
            appliesForze: hops && forze,
            restoreAnimated: scroll.restoreAnimated,
            bottomAnimated: scroll.bottomAnimated,
            restoresBeforeBottom: scroll.restoresBeforeBottom,
            bottomBeforeRestore: false,
            savedOffset: scroll.savedOffset,
            savedOffsetX: scroll.savedOffsetX,
            savedOffsetY: scroll.savedOffsetY,
            bottomOffset: scroll.bottomOffset,
            bottomX: scroll.bottomX,
            bottomY: scroll.bottomY,
            usesZeroBottomX: scroll.usesZeroBottomX,
            usesSavedXForBottom: false,
            usesSavedYForBottom: false,
            clampsBottomY: false,
            roundsBottomY: false,
            stacksScroll: false,
            invokesScroll: false,
            readsTable: false,
            usesMainQueue: hops,
            usesBackgroundQueue: false,
            foldsRefreshIntoScroll: false,
            readsRefreshApply: false,
            replacesChat: false,
            replacesFromHourSections: scroll.replacesFromHourSections,
            groupsHours: false,
            readsChat: false,
            filtersDates: false,
            clearsTextField: false,
            posts: false,
            reloadsTrades: false,
            dismissesChat: false,
            readsOrientation: false,
            usesIdentifiersMatch: false,
            trimsTradeId: false,
            resignsComposer: false,
            createsFreshTextField: false,
            readsUserInfo: false,
            storesHeight: false,
            usesChatTextFieldOutlet: false,
            schedulesTimer: false,
            loadsAvatar: false,
            changesComposerFrame: false,
            changesChatScroll: false,
            pageName: nil,
            invokesEndEditing: false,
            readsContentOffset: true,
            readsContentSize: hops
        )
    }

    func updateData(forze: Bool){
        let prev_co = self.chatTableView.contentOffset
        let prev_sect = self.sectionKeys.count
        let prev_chats = self.sortedChat.hashValue
        let grouped = ChatViewController.chatHourSections(chat: self.chat)
        self.sectionKeys = grouped.sectionKeys
        self.sortedChat = grouped.sortedChat
        let nextCount = self.sectionKeys.count
        let nextHash = self.sortedChat.hashValue
        // Reload stays outside the hop. Offsets run only on the main queue,
        // and only when the scroll schedule hops. Do not fold the poll
        // replacement into this decision.
        let schedule = ChatViewController.chatDataScrollApplySchedule(
            previousSectionCount: prev_sect,
            previousHash: prev_chats,
            nextSectionCount: nextCount,
            nextHash: nextHash,
            forze: forze,
            savedOffset: prev_co,
            contentHeight: self.chatTableView.contentSize.height,
            frameHeight: self.chatTableView.frame.size.height
        )
        if schedule.reloadsOutsideHop && !schedule.hopsReloadToMain {
            self.chatTableView.reloadData()
        }
        if schedule.hopsScrollToMain {
            print("refreshing chat...")

            DispatchQueue.main.async(execute: {
                let applied = ChatViewController.chatDataScrollApplySchedule(
                    previousSectionCount: prev_sect,
                    previousHash: prev_chats,
                    nextSectionCount: nextCount,
                    nextHash: nextHash,
                    forze: forze,
                    savedOffset: prev_co,
                    contentHeight: self.chatTableView.contentSize.height,
                    frameHeight: self.chatTableView.frame.size.height
                )
                if applied.restoresOnMain, let saved = applied.savedOffset {
                    self.chatTableView.setContentOffset(saved, animated: applied.restoreAnimated == true)
                }
                if applied.setsBottomOnMain, let bottom = applied.bottomOffset {
                    self.chatTableView.setContentOffset(bottom, animated: applied.bottomAnimated == true)
                }
            })
        }
    }
    
    
    @IBAction func sendChatTextAction(_ sender: Any) {
        let raw = self.chatTextField.text ?? ""
        let tradeId = self.trade_id
        let preflight = ChatViewController.chatSendCallbackSchedule(
            apiBase: HulaConstants.apiURL,
            tradeId: tradeId,
            draft: raw,
            httpOk: false,
            json: nil,
            phase: .preflight
        )
        if preflight.showsLengthAlert {
            let alert = UIAlertController(
                title: NSLocalizedString("Message too long", comment: ""),
                message: NSLocalizedString("Please keep trade chat messages to 300 characters or fewer.", comment: ""),
                preferredStyle: .alert
            )
            alert.addAction(UIAlertAction(title: NSLocalizedString("OK", comment: ""), style: .default, handler: nil))
            self.present(alert, animated: true, completion: nil)
            return
        }
        guard preflight.posts,
            let queryURL = preflight.requestURL,
            let postBody = preflight.postString else {
            return
        }
        //print("Sending...")
        //print("trade id: \(self.trade_id)")
        HLDataManager.sharedInstance.httpPost(urlstr: queryURL, postString: postBody, isPut: false, taskCallback: { (ok, json) in
            //print("done")
            //print(ok)
            // Clear and refresh only on the main hop, and only when
            // clearsTextField is true. Do not read refreshesChat. Reload
            // trades outside that hop, including when the draft stays.
            let outcome = ChatViewController.chatSendCallbackSchedule(
                apiBase: HulaConstants.apiURL,
                tradeId: tradeId,
                draft: raw,
                httpOk: ok,
                json: json,
                phase: .callback
            )
            if outcome.clearsOnMain {
                DispatchQueue.main.async(execute: {
                    self.chatTextField.text = outcome.keptDraft
                    self.refreshChat(forze: outcome.refreshForze)
                })
            }
            if outcome.reloadsOutsideHop {
                HLDataManager.sharedInstance.getTrades {(succ) in
                    // trades refreshed
                    print("Trades loaded from chat")
                }
            }
        })
    }
    
    
    @IBAction func closeChatAction(_ sender: Any) {
        // Reload and dismiss even when the composer still holds text, the
        // trade id is blank, or there is no chat response. Do not POST, do
        // not clear, do not refresh the thread, and do not wait for
        // getTrades. The send callback still does not dismiss.
        var draft: String? = nil
        if let field = self.chatTextField {
            draft = field.text
        }
        let close = ChatViewController.chatCloseDismiss(
            tradeId: self.trade_id,
            draft: draft,
            httpOk: false,
            json: nil
        )
        if close.reloadsTrades {
            HLDataManager.sharedInstance.getTrades{(succ) in
                // trades refreshed
                print("Trades loaded from chat")
            }
        }
        if close.dismissesChat && !close.waitsForReload {
            DispatchQueue.main.async(execute: {
                self.dismiss(animated: true, completion: nil)
            })
        }
    }
    
    
    func rotated() {
        /*
        if UIDeviceOrientationIsPortrait(UIDevice.current.orientation) {
            self.presentingViewController?.dismiss(animated: true)
            self.dismiss(animated: true)
        }
 */
    }
 
}
extension ChatViewController: UITextFieldDelegate{
    func textFieldDidBeginEditing(_ textField: UITextField) {
        let action = ChatViewController.chatTextFieldDidBeginEditing(
            keyboardHeight: self.keyboardHeight,
            viewSize: self.view.frame.size
        )
        if action.animatesUp && action.usesPassedTextField && !action.createsFreshTextField {
            self.animateTextField(textField: textField, up: action.up)
        }
        if action.resignsPassedTextField {
            textField.resignFirstResponder()
        }
        if action.resignsComposer {
            chatTextField.resignFirstResponder()
        }
    }
    func textFieldDidEndEditing(_ textField: UITextField) {
        let action = ChatViewController.chatTextFieldDidEndEditing(
            keyboardHeight: self.keyboardHeight,
            viewSize: self.view.frame.size
        )
        if action.animatesDown && action.usesPassedTextField && !action.createsFreshTextField {
            self.animateTextField(textField: textField, up: action.up)
        }
        if action.resignsPassedTextField {
            textField.resignFirstResponder()
        }
        if action.resignsComposer {
            chatTextField.resignFirstResponder()
        }
    }
    func endEditing(){
        let action = ChatViewController.chatEndEditing(
            keyboardHeight: self.keyboardHeight,
            viewSize: self.view.frame.size
        )
        if action.animatesDown {
            if action.createsFreshTextField {
                self.animateTextField(textField: UITextField(), up: action.up)
            } else if let field = self.chatTextField {
                self.animateTextField(textField: field, up: action.up)
            }
        }
        if action.resignsComposer {
            chatTextField.resignFirstResponder()
        }
    }

    /// Tap-to-dismiss for the chat composer. The animation is the down
    /// path of `chatKeyboardLift`: a fresh `UITextField()`, `up` false,
    /// duration `0.2`, and y `0`. The stored keyboard height is still
    /// `-keyboardHeight` as `movementDistance`, and that distance is not
    /// applied, including `0`, a negative height, and `216`. The composer
    /// outlet is resigned after that animation. The fresh field is not
    /// resigned. `chatKeyboardLift` keeps `resignsFirstResponder` false
    /// and `usesTextField` false. Do not fold this resign into the lift,
    /// into `chatCellAvatar`, or into `chatComposerFrame`. The load-time
    /// tap selector stays `endEditing` and still does not invoke this
    /// helper. Do not load an avatar. Do not change holder x `121` or
    /// `182`. Do not change the scroll triggers. Do not read the composer
    /// text. Do not trim. Do not use `identifiersMatch`. `textFieldDidBeginEditing`
    /// is `chatTextFieldDidBeginEditing`: the field UIKit passed in, `up`
    /// true, duration `0.3`, and no resign. Do not fold that delegate into
    /// this helper.
    /// `textFieldDidEndEditing` is `chatTextFieldDidEndEditing`: the field
    /// UIKit passed in, `up: false`, and no resign. Do not fold that
    /// delegate into this helper. `createsFreshTextField` stays true only
    /// here. `usesChatTextFieldForAnimation` stays false here.
    class func chatEndEditing(
        keyboardHeight: CGFloat,
        viewSize: CGSize
    ) -> ChatEndEditing {
        let lift = chatKeyboardLift(
            keyboardHeight: keyboardHeight,
            viewSize: viewSize,
            up: false
        )
        return ChatEndEditing(
            keyboardHeight: keyboardHeight,
            movementDistance: lift.movementDistance,
            duration: lift.duration,
            frame: lift.frame,
            up: false,
            animatesDown: true,
            offsetsY: lift.offsetsY,
            animationName: lift.animationName,
            beginsFromCurrentState: lift.beginsFromCurrentState,
            createsFreshTextField: true,
            animatesFreshTextField: true,
            usesChatTextFieldForAnimation: false,
            liftUsesTextField: lift.usesTextField,
            liftResignsFirstResponder: lift.resignsFirstResponder,
            resignsComposer: true,
            resignsFreshTextField: false,
            resignsBeforeAnimation: false,
            animatesBeforeResign: true,
            usesUpDuration: false,
            stacksLift: false,
            appliesMovement: lift.offsetsY,
            roundsY: false,
            clampsHeight: lift.clampsHeight,
            clampsSize: lift.clampsSize,
            usesCurrentOrigin: lift.usesCurrentOrigin,
            offsetsX: lift.offsetsX,
            hardcodesKeyboardHeight: false,
            hardcodesViewSize: false,
            readsKeyboardHeight: true,
            readsUserInfo: false,
            storesHeight: false,
            usesKeyboardLift: true,
            changesKeyboardLift: false,
            loadsAvatar: false,
            buildsImageURL: false,
            invokesImageLoad: false,
            changesHolderOrigin: false,
            changesChatScroll: false,
            scrollsChat: false,
            restoresChatOffset: false,
            changesComposerFrame: false,
            addsComposerTap: false,
            invokesEndEditing: false,
            changesCellChrome: false,
            changesHeaderChrome: false,
            changesRowHeight: false,
            groupsHours: false,
            usesHeaderTitle: false,
            trimsMessage: false,
            trimsComposer: false,
            readsComposerText: false,
            clearsComposer: false,
            usesIdentifiersMatch: false,
            comparesViewer: false,
            usesNoProductThumb: false,
            schedulesTimer: false,
            invalidatesTimer: false,
            recordsAnalytics: false,
            pageName: nil,
            observesOrientation: false,
            readsTable: false,
            readsContentOffset: false,
            readsWindow: false,
            readsTradeId: false,
            dismissesChat: false,
            reloadsTrades: false,
            posts: false,
            filtersDates: false,
            replacesChat: false,
            unwrapsJSON: false,
            looksUpPeerNick: false
        )
    }

    /// `textFieldDidBeginEditing` raises the chat with the text field UIKit
    /// passed in and `up` true. The animation is the up path of
    /// `chatKeyboardLift`: duration `0.3` and y `-keyboardHeight`.
    /// `movementDistance` is `-keyboardHeight` and is applied, including
    /// `0` (y stays `0`), a negative height (y moves the other way),
    /// `100.5` (not rounded), and `216`. The argument is that passed
    /// field, not a fresh `UITextField()` and not a lookup of the composer
    /// outlet. This path does not resign the passed field or the composer.
    /// `chatTextFieldDidEndEditing` stays `up` false, duration `0.2`, and
    /// y `0`. `chatEndEditing` still creates a fresh field and then
    /// resigns. Do not fold this delegate into either of those paths.
    /// `createsFreshTextField` stays false here. The show notification is
    /// `chatKeyboardWillShow`: it stores the end frame and animates the
    /// composer outlet. `usesChatTextFieldOutlet` stays false here. Do not
    /// fold that outlet into this delegate. Do not read userInfo here. Do
    /// not store a height. Do not trim. Do not use `identifiersMatch`. Do
    /// not load an avatar. Do not call `endEditing()` or
    /// `textFieldDidEndEditing`.
    class func chatTextFieldDidBeginEditing(
        keyboardHeight: CGFloat,
        viewSize: CGSize
    ) -> ChatTextFieldDidBeginEditing {
        let lift = chatKeyboardLift(
            keyboardHeight: keyboardHeight,
            viewSize: viewSize,
            up: true
        )
        return ChatTextFieldDidBeginEditing(
            keyboardHeight: keyboardHeight,
            movementDistance: lift.movementDistance,
            duration: lift.duration,
            frame: lift.frame,
            up: true,
            animatesUp: true,
            animatesDown: false,
            offsetsY: lift.offsetsY,
            animationName: lift.animationName,
            beginsFromCurrentState: lift.beginsFromCurrentState,
            usesPassedTextField: true,
            animatesPassedTextField: true,
            usesChatTextFieldOutlet: false,
            createsFreshTextField: false,
            liftUsesTextField: lift.usesTextField,
            liftResignsFirstResponder: lift.resignsFirstResponder,
            resignsComposer: false,
            resignsPassedTextField: false,
            resignsFreshTextField: false,
            routesThroughEndEditing: false,
            routesThroughDidEndEditing: false,
            invokesEndEditing: false,
            usesUpDuration: true,
            usesDownDuration: false,
            stacksLift: false,
            appliesMovement: lift.offsetsY,
            roundsY: false,
            clampsHeight: lift.clampsHeight,
            clampsSize: lift.clampsSize,
            usesCurrentOrigin: lift.usesCurrentOrigin,
            offsetsX: lift.offsetsX,
            hardcodesKeyboardHeight: false,
            hardcodesViewSize: false,
            readsKeyboardHeight: true,
            readsUserInfo: false,
            storesHeight: false,
            usesKeyboardLift: true,
            changesKeyboardLift: false,
            loadsAvatar: false,
            buildsImageURL: false,
            invokesImageLoad: false,
            changesHolderOrigin: false,
            changesChatScroll: false,
            scrollsChat: false,
            restoresChatOffset: false,
            changesComposerFrame: false,
            addsComposerTap: false,
            changesCellChrome: false,
            changesHeaderChrome: false,
            changesRowHeight: false,
            groupsHours: false,
            usesHeaderTitle: false,
            trimsMessage: false,
            trimsComposer: false,
            readsComposerText: false,
            clearsComposer: false,
            usesIdentifiersMatch: false,
            comparesViewer: false,
            usesNoProductThumb: false,
            schedulesTimer: false,
            invalidatesTimer: false,
            recordsAnalytics: false,
            pageName: nil,
            observesOrientation: false,
            readsTable: false,
            readsContentOffset: false,
            readsWindow: false,
            readsTradeId: false,
            dismissesChat: false,
            reloadsTrades: false,
            posts: false,
            filtersDates: false,
            replacesChat: false,
            unwrapsJSON: false,
            looksUpPeerNick: false
        )
    }

    /// `textFieldDidEndEditing` lowers the chat with the text field UIKit
    /// passed in and `up` false. The animation is the down path of
    /// `chatKeyboardLift`: duration `0.2` and y `0`. `movementDistance` is
    /// still `-keyboardHeight` and is not applied, including `0`, a
    /// negative height, `100.5`, and `216`. The argument is that passed
    /// field, not a fresh `UITextField()` and not a lookup of the composer
    /// outlet. This path does not resign the passed field or the composer.
    /// `chatEndEditing` still creates a fresh field and then resigns. Do
    /// not fold this delegate into that resign. `createsFreshTextField`
    /// stays false here. `textFieldDidBeginEditing` is
    /// `chatTextFieldDidBeginEditing`: the field UIKit passed in, `up`
    /// true, duration `0.3`, and no resign. Do not route begin editing
    /// through this helper. `up` stays false here. `keyboardWillShow` still stores
    /// `UIKeyboardFrameEndUserInfoKey` and animates up with the outlet.
    /// Do not read userInfo here. Do not trim. Do not use
    /// `identifiersMatch`. Do not load an avatar. Do not call
    /// `endEditing()`.
    class func chatTextFieldDidEndEditing(
        keyboardHeight: CGFloat,
        viewSize: CGSize
    ) -> ChatTextFieldDidEndEditing {
        let lift = chatKeyboardLift(
            keyboardHeight: keyboardHeight,
            viewSize: viewSize,
            up: false
        )
        return ChatTextFieldDidEndEditing(
            keyboardHeight: keyboardHeight,
            movementDistance: lift.movementDistance,
            duration: lift.duration,
            frame: lift.frame,
            up: false,
            animatesDown: true,
            offsetsY: lift.offsetsY,
            animationName: lift.animationName,
            beginsFromCurrentState: lift.beginsFromCurrentState,
            usesPassedTextField: true,
            animatesPassedTextField: true,
            usesChatTextFieldOutlet: false,
            createsFreshTextField: false,
            liftUsesTextField: lift.usesTextField,
            liftResignsFirstResponder: lift.resignsFirstResponder,
            resignsComposer: false,
            resignsPassedTextField: false,
            resignsFreshTextField: false,
            routesThroughEndEditing: false,
            invokesEndEditing: false,
            usesUpDuration: false,
            stacksLift: false,
            appliesMovement: lift.offsetsY,
            roundsY: false,
            clampsHeight: lift.clampsHeight,
            clampsSize: lift.clampsSize,
            usesCurrentOrigin: lift.usesCurrentOrigin,
            offsetsX: lift.offsetsX,
            hardcodesKeyboardHeight: false,
            hardcodesViewSize: false,
            readsKeyboardHeight: true,
            readsUserInfo: false,
            storesHeight: false,
            usesKeyboardLift: true,
            changesKeyboardLift: false,
            loadsAvatar: false,
            buildsImageURL: false,
            invokesImageLoad: false,
            changesHolderOrigin: false,
            changesChatScroll: false,
            scrollsChat: false,
            restoresChatOffset: false,
            changesComposerFrame: false,
            addsComposerTap: false,
            changesCellChrome: false,
            changesHeaderChrome: false,
            changesRowHeight: false,
            groupsHours: false,
            usesHeaderTitle: false,
            trimsMessage: false,
            trimsComposer: false,
            readsComposerText: false,
            clearsComposer: false,
            usesIdentifiersMatch: false,
            comparesViewer: false,
            usesNoProductThumb: false,
            schedulesTimer: false,
            invalidatesTimer: false,
            recordsAnalytics: false,
            pageName: nil,
            observesOrientation: false,
            readsTable: false,
            readsContentOffset: false,
            readsWindow: false,
            readsTradeId: false,
            dismissesChat: false,
            reloadsTrades: false,
            posts: false,
            filtersDates: false,
            replacesChat: false,
            unwrapsJSON: false,
            looksUpPeerNick: false
        )
    }
    
    /// Keyboard lift for the chat composer. `movementDistance` is
    /// `-keyboardHeight`. The frame starts at origin `(0, 0)` with the
    /// passed view size. Only `up` offsets y by that distance and uses
    /// duration `0.3`. Down keeps y at `0` and uses duration `0.2`. The
    /// distance is still `-keyboardHeight` on the way down; it is not
    /// applied. A height of `0` still takes the up duration when `up` is
    /// true, and the frame stays at y `0`. A negative height is not
    /// clamped and is not passed through `abs`: up then moves y the other
    /// way. Width and height of the frame are the view size, including
    /// `0` and a negative width. Do not inset the width. Do not read the
    /// text field. Do not resign first responder. Do not start from the
    /// current origin, so a second up does not stack.
    /// `textFieldDidBeginEditing` is `chatTextFieldDidBeginEditing` and
    /// passes the existing field with `up: true` and does not resign.
    /// `textFieldDidEndEditing` is `chatTextFieldDidEndEditing` and passes
    /// the existing field with `up: false` and does not resign.
    /// `endEditing` is `chatEndEditing`: `up: false`, then the composer
    /// resign. Do not fold those delegates into this lift. The stored height comes
    /// from `chatKeyboardHeight`. Do not fold that lookup in here. Do not
    /// fold this into `chatSectionHeaderChrome`, `chatRowHeight`, or
    /// `chatCellChrome`. This step does not change header chrome, row
    /// height, cell chrome, hour grouping, or title rules. It does not
    /// trim, dismiss, post, reload trades, filter dates, replace the
    /// polled chat, or unwrap JSON.
    class func chatKeyboardLift(
        keyboardHeight: CGFloat,
        viewSize: CGSize,
        up: Bool
    ) -> ChatKeyboardLift {
        let movementDistance: CGFloat = -keyboardHeight
        func decision(
            duration: Double,
            frame: CGRect,
            offsetsY: Bool
        ) -> ChatKeyboardLift {
            return ChatKeyboardLift(
                keyboardHeight: keyboardHeight,
                movementDistance: movementDistance,
                duration: duration,
                frame: frame,
                offsetsY: offsetsY,
                animationName: "animateTextField",
                beginsFromCurrentState: true,
                usesTextField: false,
                resignsFirstResponder: false,
                hardcodesKeyboardHeight: false,
                hardcodesViewSize: false,
                clampsHeight: false,
                clampsSize: false,
                usesCurrentOrigin: false,
                offsetsX: false,
                changesHeaderChrome: false,
                changesRowHeight: false,
                changesCellChrome: false,
                groupsHours: false,
                usesHeaderTitle: false,
                trimsMessage: false,
                usesIdentifiersMatch: false,
                dismissesChat: false,
                posts: false,
                reloadsTrades: false,
                filtersDates: false,
                replacesChat: false,
                unwrapsJSON: false
            )
        }
        var duration: Double = 0.2
        var frame = CGRect(origin: CGPoint(x: 0, y: 0), size: viewSize)
        if up {
            frame = frame.offsetBy(dx: 0, dy: movementDistance)
            duration = 0.3
            return decision(duration: duration, frame: frame, offsetsY: true)
        }
        return decision(duration: duration, frame: frame, offsetsY: false)
    }

    /// Height stored from `keyboardWillShow`. The value is
    /// `UIKeyboardFrameEndUserInfoKey` as `NSValue`, then
    /// `cgRectValue.height`. Origin and width are ignored. The begin-frame
    /// key is ignored. Nil userInfo, a missing end key, `NSNull`, a string
    /// (including `"0"`, `" "`, `"216"`, and surrounding spaces), an array,
    /// or a dictionary does not store and does not animate. A height of
    /// `0` or a negative height still stores and still animates up. Do not
    /// clamp. Do not take `abs`. Do not trim a string into a number. The
    /// call site assigns `keyboardHeight` only when `storesHeight` is true.
    /// The composer outlet choice is `chatKeyboardWillShow`. `usesTextField`
    /// stays false here. Do not fold the lift math or the outlet into this
    /// helper. Do not read the text field. Do not resign first responder.
    /// Do not change header chrome, row height, cell chrome, or title rules.
    class func chatKeyboardHeight(userInfo: [AnyHashable: Any]?) -> ChatKeyboardHeight {
        func decision(
            storesHeight: Bool,
            height: CGFloat?,
            animatesUp: Bool
        ) -> ChatKeyboardHeight {
            return ChatKeyboardHeight(
                storesHeight: storesHeight,
                height: height,
                animatesUp: animatesUp,
                readsEndFrameKey: true,
                readsBeginFrameKey: false,
                usesOrigin: false,
                usesWidth: false,
                clampsHeight: false,
                usesTextField: false,
                resignsFirstResponder: false,
                changesHeaderChrome: false,
                changesRowHeight: false,
                changesCellChrome: false,
                groupsHours: false,
                usesHeaderTitle: false,
                trimsMessage: false,
                usesIdentifiersMatch: false,
                dismissesChat: false,
                posts: false,
                reloadsTrades: false,
                filtersDates: false,
                replacesChat: false,
                unwrapsJSON: false
            )
        }
        if let keyboardFrame = userInfo?[UIKeyboardFrameEndUserInfoKey] as? NSValue {
            return decision(
                storesHeight: true,
                height: keyboardFrame.cgRectValue.height,
                animatesUp: true
            )
        }
        return decision(storesHeight: false, height: nil, animatesUp: false)
    }

    /// `keyboardWillShow` stores `chatKeyboardHeight` and, only when that
    /// value stores, animates the composer outlet `chatTextField` with
    /// `up` equal to `animatesUp`. The outlet choice is this helper.
    /// `chatKeyboardHeight.usesTextField` stays false. Begin editing stays
    /// `chatTextFieldDidBeginEditing`, where `usesChatTextFieldOutlet` stays
    /// false and userInfo is not read. Do not fold the outlet into begin
    /// editing, into `chatTextFieldDidEndEditing`, or into `chatEndEditing`.
    /// This path does not resign and does not create a fresh field. A
    /// string `"216"` or `" 216 "` does not store and does not animate.
    /// An `NSValue` end frame still stores. Height `0` still animates up.
    /// A negative height is not clamped. `100.5` is not rounded. A second
    /// call does not stack. Do not call `keyboardWillShow` from tests.
    class func chatKeyboardWillShow(
        userInfo: [AnyHashable: Any]?,
        viewSize: CGSize
    ) -> ChatKeyboardWillShow {
        let update = chatKeyboardHeight(userInfo: userInfo)
        let stores = update.storesHeight && (update.height != nil)
        let goesUp = stores && update.animatesUp
        let storedHeight: CGFloat = update.height ?? CGFloat(0)
        var lift: ChatKeyboardLift? = nil
        if stores {
            lift = chatKeyboardLift(
                keyboardHeight: storedHeight,
                viewSize: viewSize,
                up: goesUp
            )
        }
        let frame = lift?.frame ?? CGRect.zero
        let duration = lift?.duration ?? 0.0
        let movement = lift?.movementDistance ?? CGFloat(0)
        return ChatKeyboardWillShow(
            storesHeight: update.storesHeight,
            height: update.height,
            keyboardHeight: stores ? storedHeight : CGFloat(0),
            movementDistance: movement,
            duration: duration,
            frame: frame,
            up: goesUp,
            animatesUp: goesUp,
            animatesDown: stores && !goesUp,
            offsetsY: lift?.offsetsY ?? false,
            animationName: lift?.animationName ?? "",
            beginsFromCurrentState: lift?.beginsFromCurrentState ?? false,
            usesChatTextFieldOutlet: stores,
            animatesComposerOutlet: stores,
            usesPassedTextField: false,
            createsFreshTextField: false,
            liftUsesTextField: lift?.usesTextField ?? false,
            liftResignsFirstResponder: lift?.resignsFirstResponder ?? false,
            resignsComposer: false,
            resignsPassedTextField: false,
            resignsFreshTextField: false,
            routesThroughBeginEditing: false,
            routesThroughEndEditing: false,
            routesThroughDidEndEditing: false,
            invokesEndEditing: false,
            usesUpDuration: goesUp,
            usesDownDuration: stores && !goesUp,
            stacksLift: false,
            appliesMovement: lift?.offsetsY ?? false,
            appliesFrame: stores,
            roundsY: false,
            clampsHeight: false,
            clampsSize: false,
            usesCurrentOrigin: false,
            offsetsX: false,
            hardcodesKeyboardHeight: false,
            hardcodesViewSize: false,
            readsKeyboardHeight: true,
            readsUserInfo: true,
            readsEndFrameKey: update.readsEndFrameKey,
            readsBeginFrameKey: update.readsBeginFrameKey,
            usesOrigin: update.usesOrigin,
            usesWidth: update.usesWidth,
            heightUsesTextField: update.usesTextField,
            usesKeyboardLift: stores,
            changesKeyboardLift: false,
            loadsAvatar: false,
            buildsImageURL: false,
            invokesImageLoad: false,
            changesHolderOrigin: false,
            changesChatScroll: false,
            scrollsChat: false,
            restoresChatOffset: false,
            changesComposerFrame: false,
            addsComposerTap: false,
            changesCellChrome: false,
            changesHeaderChrome: false,
            changesRowHeight: false,
            groupsHours: false,
            usesHeaderTitle: false,
            trimsMessage: false,
            trimsComposer: false,
            readsComposerText: false,
            clearsComposer: false,
            usesIdentifiersMatch: false,
            comparesViewer: false,
            usesNoProductThumb: false,
            schedulesTimer: false,
            invalidatesTimer: false,
            recordsAnalytics: false,
            pageName: nil,
            observesOrientation: false,
            readsTable: false,
            readsContentOffset: false,
            readsWindow: false,
            readsTradeId: false,
            dismissesChat: false,
            reloadsTrades: false,
            posts: false,
            filtersDates: false,
            replacesChat: false,
            unwrapsJSON: false,
            looksUpPeerNick: false
        )
    }

    /// Keyboard observer identity for appear and disappear. Appear adds
    /// `UIKeyboardWillShow` with selector `keyboardWillShow` and
    /// `object: nil`. Disappear removes that same name with
    /// `object: self.view.window`. A non-nil window does not match the
    /// nil add object, so that remove does not unregister the appear
    /// observer. A nil window is passed through: both objects are then
    /// nil, and `objectsMatch` is true only in that case. Do not rewrite
    /// a nil window into a placeholder. Do not pass the window on add.
    /// Do not pass nil on remove in order to force a match. There is no
    /// `UIKeyboardWillHide`, did-show, did-hide, or frame-change observer.
    /// This is not `removeObserver(self)` and does not remove the
    /// orientation observer. That registration is `chatOrientationObserver`
    /// on `viewDidLoad` only. Disappear still does not remove it. Do not
    /// fold that observer in here. `observesOrientation` stays false. Do
    /// not read userInfo. Do not store a height. Do not animate. Do not fold this into
    /// `chatKeyboardLift` or `chatKeyboardHeight`. The refresh timer stays
    /// in `chatRefreshTimer`: `4` seconds in `viewDidLoad`, `10` seconds
    /// in `viewWillAppear`, invalidate without a new timer in
    /// `viewWillDisappear`. Do not fold that timer in here.
    /// `schedulesTimer` and `invalidatesTimer` stay false. Screen view
    /// `chat` stays in `chatAppearAnalytics`, after the timer reschedule
    /// in `viewWillAppear`. Do not move that call here.
    class func chatKeyboardObserver(window: UIWindow?) -> ChatKeyboardObserver {
        let addObject: AnyObject? = nil
        var storedWindow: AnyObject? = nil
        if let window = window {
            storedWindow = window
        }
        var removeObject: AnyObject? = nil
        if let window = window {
            removeObject = window
        }
        func matches(_ lhs: AnyObject?, _ rhs: AnyObject?) -> Bool {
            return lhs === rhs
        }
        return ChatKeyboardObserver(
            notificationName: NSNotification.Name.UIKeyboardWillShow,
            selector: #selector(ChatViewController.keyboardWillShow(_:)),
            addObject: addObject,
            removeObject: removeObject,
            objectsMatch: matches(addObject, removeObject),
            addsOnAppear: true,
            removesOnDisappear: true,
            addsOnDisappear: false,
            removesOnAppear: false,
            addObjectIsNil: addObject == nil,
            removeObjectIsWindow: matches(removeObject, storedWindow),
            usesWindowOnAdd: (window != nil) && matches(addObject, storedWindow),
            forcesMatchingObjects: false,
            rewritesNilWindow: false,
            hardcodesWindow: false,
            readsWindowFrame: false,
            clampsWindow: false,
            observesWillHide: false,
            observesDidShow: false,
            observesDidHide: false,
            observesWillChangeFrame: false,
            observesOrientation: false,
            removesAllObservers: false,
            readsUserInfo: false,
            storesHeight: false,
            animates: false,
            changesLift: false,
            schedulesTimer: false,
            invalidatesTimer: false,
            recordsAnalytics: false,
            changesHeaderChrome: false,
            changesRowHeight: false,
            changesCellChrome: false,
            groupsHours: false,
            usesHeaderTitle: false,
            trimsMessage: false,
            usesIdentifiersMatch: false,
            dismissesChat: false,
            posts: false,
            reloadsTrades: false,
            filtersDates: false,
            replacesChat: false,
            unwrapsJSON: false
        )
    }

    /// Chat poll timer. `viewDidLoad` schedules `refreshChat` every `4`
    /// seconds and does not invalidate first: the timer is not valid yet.
    /// `viewWillAppear` invalidates that timer and schedules `refreshChat`
    /// every `10` seconds. `viewWillDisappear` invalidates and does not
    /// schedule another timer. Scheduled timers repeat, pass `userInfo`
    /// nil, and use `Timer.scheduledTimer` on the default run loop. The
    /// selector stays `refreshChat:` on the existing `refreshChat(forze:)`
    /// method. Do not add a zero-argument overload. Do not fire
    /// immediately. Do not use `0` or a negative interval. A second appear
    /// still uses `10`; it does not stack on `4`. Do not fold this into
    /// `chatKeyboardObserver`. That helper keeps `schedulesTimer` and
    /// `invalidatesTimer` false. Do not move `ga("chat")` here.
    /// `recordsAnalytics` stays false. The page name stays in
    /// `chatAppearAnalytics`. Do not read a trade id. Do not trim.
    /// Do not change header chrome, row height, cell chrome, the lift, or
    /// the keyboard height lookup.
    class func chatRefreshTimer(phase: ChatRefreshTimerPhase) -> ChatRefreshTimer {
        let selector = #selector(ChatViewController.refreshChat(forze:))
        func matchesInterval(_ value: TimeInterval?, _ expected: TimeInterval) -> Bool {
            guard let value = value else {
                return false
            }
            return value == expected
        }
        func decision(
            phaseName: String,
            interval: TimeInterval?,
            schedules: Bool,
            invalidatesExisting: Bool
        ) -> ChatRefreshTimer {
            return ChatRefreshTimer(
                phaseName: phaseName,
                interval: interval,
                repeats: schedules,
                selector: selector,
                userInfo: nil,
                schedules: schedules,
                invalidatesExisting: invalidatesExisting,
                reschedules: schedules && invalidatesExisting,
                registersSelector: schedules,
                passesUserInfo: false,
                firesImmediately: false,
                usesScheduledTimer: schedules,
                usesCommonModes: false,
                customizesTolerance: false,
                hardcodesTarget: false,
                usesLoadInterval: matchesInterval(interval, 4),
                usesAppearInterval: matchesInterval(interval, 10),
                recordsAnalytics: false,
                analyticsName: nil,
                changesKeyboardObserver: false,
                readsTradeId: false,
                trimsTradeId: false,
                readsWindow: false,
                readsUserInfo: false,
                storesHeight: false,
                animates: false,
                changesLift: false,
                changesHeaderChrome: false,
                changesRowHeight: false,
                changesCellChrome: false,
                groupsHours: false,
                usesHeaderTitle: false,
                trimsMessage: false,
                usesIdentifiersMatch: false,
                dismissesChat: false,
                posts: false,
                reloadsTrades: false,
                filtersDates: false,
                replacesChat: false,
                unwrapsJSON: false
            )
        }
        switch phase {
        case .didLoad:
            return decision(
                phaseName: "viewDidLoad",
                interval: 4,
                schedules: true,
                invalidatesExisting: false
            )
        case .willAppear:
            return decision(
                phaseName: "viewWillAppear",
                interval: 10,
                schedules: true,
                invalidatesExisting: true
            )
        case .willDisappear:
            return decision(
                phaseName: "viewWillDisappear",
                interval: nil,
                schedules: false,
                invalidatesExisting: true
            )
        }
    }

    /// Screen view recorded after the appear timer reschedule.
    /// `viewWillAppear` calls `ga` with page `chat`. `viewDidLoad` and
    /// `viewWillDisappear` do not. The page name is the literal `chat`.
    /// Do not trim it. `" chat "`, `"Chat"`, `"CHAT"`, `"chat "`, and
    /// `"refreshChat"` are not the page. A second appear stays `chat`.
    /// Do not fold this into `chatRefreshTimer` or `chatKeyboardObserver`.
    /// Those helpers keep `recordsAnalytics` false. The timer intervals
    /// stay `4` and `10`. Do not invalidate on load. Do not reschedule
    /// on disappear. Do not read a trade id, a window, or keyboard
    /// userInfo. Do not change the lift, header chrome, row height, or
    /// cell chrome. The orientation observer is `chatOrientationObserver`.
    /// Do not fold it here. `observesOrientation` stays false.
    /// `changesAllowRotation` and `removesOrientationObserver` stay false.
    /// `viewDidLoad` still adds `UIDeviceOrientationDidChange` with
    /// selector `rotated` and object nil, and sets `allowRotation` true.
    /// Disappear still does not remove that observer and does not set
    /// `allowRotation` back to false. `observesOrientation` on
    /// `chatKeyboardObserver` stays false. This helper does not send the
    /// tracker hit itself. The call site still calls `ga` only when
    /// `recordsAnalytics` is true and `pageName` is present.
    class func chatAppearAnalytics(phase: ChatAppearAnalyticsPhase) -> ChatAppearAnalytics {
        let chatPage = "chat"
        func isChatPage(_ name: String?) -> Bool {
            guard let name = name else {
                return false
            }
            return name == chatPage
        }
        func decision(
            phaseName: String,
            recordsAnalytics: Bool
        ) -> ChatAppearAnalytics {
            var pageName: String? = nil
            if recordsAnalytics {
                pageName = chatPage
            }
            let isLoad = phaseName == "viewDidLoad"
            let isAppear = phaseName == "viewWillAppear"
            let isDisappear = phaseName == "viewWillDisappear"
            return ChatAppearAnalytics(
                phaseName: phaseName,
                recordsAnalytics: recordsAnalytics,
                pageName: pageName,
                usesChatPage: isChatPage(pageName),
                recordsOnLoad: recordsAnalytics && isLoad,
                recordsOnAppear: recordsAnalytics && isAppear,
                recordsOnDisappear: recordsAnalytics && isDisappear,
                trimsPageName: false,
                lowercasesPageName: false,
                changesRefreshTimer: false,
                changesKeyboardObserver: false,
                schedulesTimer: false,
                invalidatesTimer: false,
                invokesTracker: false,
                requiresTracker: false,
                observesOrientation: false,
                changesAllowRotation: false,
                removesOrientationObserver: false,
                readsTradeId: false,
                trimsTradeId: false,
                readsWindow: false,
                readsUserInfo: false,
                storesHeight: false,
                animates: false,
                changesLift: false,
                changesHeaderChrome: false,
                changesRowHeight: false,
                changesCellChrome: false,
                groupsHours: false,
                usesHeaderTitle: false,
                trimsMessage: false,
                usesIdentifiersMatch: false,
                dismissesChat: false,
                posts: false,
                reloadsTrades: false,
                filtersDates: false,
                replacesChat: false,
                unwrapsJSON: false
            )
        }
        switch phase {
        case .didLoad:
            return decision(phaseName: "viewDidLoad", recordsAnalytics: false)
        case .willAppear:
            return decision(phaseName: "viewWillAppear", recordsAnalytics: true)
        case .willDisappear:
            return decision(phaseName: "viewWillDisappear", recordsAnalytics: false)
        }
    }

    /// Device-orientation registration for the chat screen.
    /// `viewDidLoad` adds `UIDeviceOrientationDidChange` with selector
    /// `rotated` and object nil, then sets `allowRotation` true. That
    /// true value is what `AppDelegate` compares with `== true` to allow
    /// `.allButUpsideDown`. `viewWillAppear` does not add, remove, or
    /// write the flag. `viewWillDisappear` does not remove the observer
    /// and does not set `allowRotation` back to false. Nil is not false.
    /// Do not pass the window on add. Do not pass nil on remove. A nil
    /// object is the notification object, not `identifiersMatch(nil, "")`.
    /// The selector is `rotated`, not `rotated:`. Do not invoke `rotated`.
    /// `rotated()` stays empty, and `shouldAutoDismissForOrientation`
    /// stays false for portrait and landscape. Do not fold this into
    /// `chatAppearAnalytics` or `chatKeyboardObserver`. Both keep
    /// `observesOrientation` false. Do not record `chat`. Do not change
    /// the 4-second or 10-second poll. A second load stays the same name
    /// and stays enabled. It does not concatenate the notification name.
    /// It does not paint `chatTextFrame` or add the `endEditing` tap.
    /// That chrome is `chatComposerFrame`. `changesComposerFrame` stays
    /// false.
    class func chatOrientationObserver(phase: ChatOrientationObserverPhase) -> ChatOrientationObserver {
        let name = NSNotification.Name.UIDeviceOrientationDidChange
        let selector = #selector(ChatViewController.rotated)
        func decision(
            phaseName: String,
            addsObserver: Bool,
            setsAllowRotation: Bool
        ) -> ChatOrientationObserver {
            let isLoad = phaseName == "viewDidLoad"
            let isAppear = phaseName == "viewWillAppear"
            let isDisappear = phaseName == "viewWillDisappear"
            var allow: Bool? = nil
            var mask: UIInterfaceOrientationMask? = nil
            if setsAllowRotation {
                allow = true
                mask = UIInterfaceOrientationMask.allButUpsideDown
            }
            var usesMask = false
            if let mask = mask {
                usesMask = mask.rawValue == UIInterfaceOrientationMask.allButUpsideDown.rawValue
            }
            return ChatOrientationObserver(
                phaseName: phaseName,
                notificationName: name,
                selector: selector,
                object: nil,
                removeObject: nil,
                addsObserver: addsObserver,
                removesObserver: false,
                addsOnLoad: addsObserver && isLoad,
                addsOnAppear: addsObserver && isAppear,
                addsOnDisappear: addsObserver && isDisappear,
                removesOnLoad: false,
                removesOnAppear: false,
                removesOnDisappear: false,
                addObjectIsNil: true,
                usesWindow: false,
                readsWindow: false,
                passesNilToRemove: false,
                removesAllObservers: false,
                setsAllowRotation: setsAllowRotation,
                allowRotation: allow,
                orientationMask: mask,
                usesAllButUpsideDown: usesMask,
                restoresPortrait: false,
                treatsNilAsEnabled: false,
                observesOrientation: addsObserver,
                registersSelector: addsObserver,
                invokesHandler: false,
                dismissesChat: false,
                changesAutoDismiss: false,
                dismissesOnPortrait: false,
                dismissesOnLandscape: false,
                trimsNotificationName: false,
                lowercasesNotificationName: false,
                trimsSelector: false,
                lowercasesSelector: false,
                recordsAnalytics: false,
                pageName: nil,
                changesAppearAnalytics: false,
                changesKeyboardObserver: false,
                changesRefreshTimer: false,
                schedulesTimer: false,
                invalidatesTimer: false,
                readsTradeId: false,
                trimsTradeId: false,
                readsUserInfo: false,
                storesHeight: false,
                animates: false,
                changesLift: false,
                changesHeaderChrome: false,
                changesRowHeight: false,
                changesCellChrome: false,
                groupsHours: false,
                usesHeaderTitle: false,
                trimsMessage: false,
                usesIdentifiersMatch: false,
                posts: false,
                reloadsTrades: false,
                filtersDates: false,
                replacesChat: false,
                unwrapsJSON: false,
                changesComposerFrame: false,
                appliesComposerFrame: false,
                addsComposerTap: false
            )
        }
        switch phase {
        case .didLoad:
            return decision(
                phaseName: "viewDidLoad",
                addsObserver: true,
                setsAllowRotation: true
            )
        case .willAppear:
            return decision(
                phaseName: "viewWillAppear",
                addsObserver: false,
                setsAllowRotation: false
            )
        case .willDisappear:
            return decision(
                phaseName: "viewWillDisappear",
                addsObserver: false,
                setsAllowRotation: false
            )
        }
    }

    /// Composer chrome for the chat text field. `viewDidLoad` sets corner
    /// radius `15`, border color white at alpha `0.8`, `masksToBounds`
    /// true, and border width `1.0`, then adds a tap recognizer whose
    /// action is `endEditing` (not `endEditing:`). `viewWillAppear` and
    /// `viewWillDisappear` do not paint and do not add another tap. Nil
    /// radius is not `0`. Nil mask is not `false`. A second load stays
    /// at `15` and does not become `30`. Do not customize the tap count.
    /// Do not call `endEditing`. Do not resign first responder. Do not
    /// fold this into `chatOrientationObserver`, `chatAppearAnalytics`,
    /// or `chatKeyboardObserver`. The chat scroll is `chatDataScroll`.
    /// This helper keeps `changesChatScroll` false. Do not trim.
    /// `identifiersMatch(nil, "")` stays true and must not decide the
    /// chrome.
    class func chatComposerFrame(phase: ChatComposerFramePhase) -> ChatComposerFrame {
        let radius: CGFloat = 15
        let width: CGFloat = 1.0
        let red: CGFloat = 1
        let green: CGFloat = 1
        let blue: CGFloat = 1
        let alpha: CGFloat = 0.8
        let selector = #selector(ChatViewController.endEditing)
        func decision(
            phaseName: String,
            appliesChrome: Bool,
            addsTapRecognizer: Bool
        ) -> ChatComposerFrame {
            let isLoad = phaseName == "viewDidLoad"
            let isAppear = phaseName == "viewWillAppear"
            let isDisappear = phaseName == "viewWillDisappear"
            var corner: CGFloat? = nil
            var paintedWidth: CGFloat? = nil
            var masks: Bool? = nil
            var paintedRed: CGFloat? = nil
            var paintedGreen: CGFloat? = nil
            var paintedBlue: CGFloat? = nil
            var paintedAlpha: CGFloat? = nil
            var color: UIColor? = nil
            var taps: Int? = nil
            var kind: String? = nil
            if appliesChrome {
                corner = radius
                paintedWidth = width
                masks = true
                paintedRed = red
                paintedGreen = green
                paintedBlue = blue
                paintedAlpha = alpha
                color = UIColor(red: red, green: green, blue: blue, alpha: alpha)
            }
            if addsTapRecognizer {
                taps = 1
                kind = "tap"
            }
            var translucent = false
            if let paintedRed = paintedRed, let paintedGreen = paintedGreen, let paintedBlue = paintedBlue, let paintedAlpha = paintedAlpha {
                translucent = paintedRed == red && paintedGreen == green && paintedBlue == blue && paintedAlpha == alpha
            }
            var opaque = false
            if let paintedAlpha = paintedAlpha {
                opaque = paintedAlpha == 1
            }
            var clear = false
            if let paintedAlpha = paintedAlpha {
                clear = paintedAlpha == 0
            }
            return ChatComposerFrame(
                phaseName: phaseName,
                appliesChrome: appliesChrome,
                appliesOnLoad: appliesChrome && isLoad,
                appliesOnAppear: appliesChrome && isAppear,
                appliesOnDisappear: appliesChrome && isDisappear,
                cornerRadius: corner,
                borderWidth: paintedWidth,
                masksToBounds: masks,
                borderRed: paintedRed,
                borderGreen: paintedGreen,
                borderBlue: paintedBlue,
                borderAlpha: paintedAlpha,
                borderColor: color,
                usesTranslucentWhite: translucent,
                usesOpaqueWhite: opaque,
                usesClearBorder: clear,
                usesLayerMasksToBounds: masks == true,
                usesViewClipsToBounds: false,
                stacksRadius: false,
                addsTapRecognizer: addsTapRecognizer,
                addsTapOnLoad: addsTapRecognizer && isLoad,
                addsTapOnAppear: addsTapRecognizer && isAppear,
                addsTapOnDisappear: addsTapRecognizer && isDisappear,
                tapSelector: selector,
                recognizerKind: kind,
                numberOfTapsRequired: taps,
                customizesTapCount: false,
                customizesCancelsTouches: false,
                usesControllerTarget: addsTapRecognizer,
                usesTextFieldTarget: false,
                usesWindowTarget: false,
                invokesEndEditing: false,
                resignsFirstResponder: false,
                usesTextField: false,
                readsText: false,
                trimsText: false,
                trimsSelector: false,
                lowercasesSelector: false,
                changesKeyboardLift: false,
                animates: false,
                observesOrientation: false,
                changesAllowRotation: false,
                removesOrientationObserver: false,
                changesOrientationObserver: false,
                recordsAnalytics: false,
                pageName: nil,
                changesAppearAnalytics: false,
                changesKeyboardObserver: false,
                changesRefreshTimer: false,
                schedulesTimer: false,
                invalidatesTimer: false,
                readsTradeId: false,
                trimsTradeId: false,
                readsWindow: false,
                readsUserInfo: false,
                storesHeight: false,
                readsKeyboardHeight: false,
                changesHeaderChrome: false,
                changesRowHeight: false,
                changesCellChrome: false,
                groupsHours: false,
                usesHeaderTitle: false,
                trimsMessage: false,
                usesIdentifiersMatch: false,
                dismissesChat: false,
                posts: false,
                reloadsTrades: false,
                filtersDates: false,
                replacesChat: false,
                unwrapsJSON: false,
                changesBackground: false,
                changesChatScroll: false,
                scrollsChat: false,
                restoresChatOffset: false
            )
        }
        switch phase {
        case .didLoad:
            return decision(
                phaseName: "viewDidLoad",
                appliesChrome: true,
                addsTapRecognizer: true
            )
        case .willAppear:
            return decision(
                phaseName: "viewWillAppear",
                appliesChrome: false,
                addsTapRecognizer: false
            )
        case .willDisappear:
            return decision(
                phaseName: "viewWillDisappear",
                appliesChrome: false,
                addsTapRecognizer: false
            )
        }
    }

    func animateTextField(textField: UITextField, up: Bool){
        let lift = ChatViewController.chatKeyboardLift(
            keyboardHeight: keyboardHeight,
            viewSize: self.view.frame.size,
            up: up
        )
        //print(keyboardHeight)
        UIView.beginAnimations(lift.animationName, context: nil)
        UIView.setAnimationBeginsFromCurrentState(lift.beginsFromCurrentState)
        UIView.setAnimationDuration(lift.duration)
        self.view.frame = lift.frame
        UIView.commitAnimations()
    }
    
    func keyboardWillShow(_ notification: Notification) {
        let update = ChatViewController.chatKeyboardHeight(userInfo: notification.userInfo)
        let viewSize: CGSize
        if update.storesHeight {
            viewSize = self.view.frame.size
        } else {
            viewSize = CGSize.zero
        }
        let action = ChatViewController.chatKeyboardWillShow(
            userInfo: notification.userInfo,
            viewSize: viewSize
        )
        if action.storesHeight, let height = action.height {
            keyboardHeight = height
            if action.usesChatTextFieldOutlet && !action.usesPassedTextField && !action.createsFreshTextField {
                self.animateTextField(textField: chatTextField, up: action.up)
            }
        }
        if action.resignsComposer {
            chatTextField.resignFirstResponder()
        }
    }
}

extension ChatViewController: UITableViewDelegate, UITableViewDataSource{
    /// Section count call site. `numberOfSections` stays
    /// `sectionKeys.count`. Do not count comments. Do not count
    /// `sortedChat` keys. Extra dictionary keys that are not in
    /// `sectionKeys` do not add a section. Duplicate keys still count
    /// as separate sections. Do not trim a key. Do not call
    /// `numberOfSections` from tests. Do not load the chat table.
    class func chatSectionCountApplySchedule(
        sectionKeys: [String]
    ) -> ChatSectionCountApplySchedule {
        return ChatSectionCountApplySchedule(
            count: sectionKeys.count,
            readsSectionKeys: true,
            readsSortedChat: false,
            countsComments: false,
            uniqueKeys: false,
            clampsCount: false,
            trimsKey: false,
            callsNumberOfSections: false,
            callsNumberOfRows: false,
            readsTable: false,
            readsIndexPath: false,
            measuresHeight: false,
            paintsChrome: false,
            loadsAvatar: false,
            movesHolderX: false,
            foldsHeightIntoCount: false,
            readsHeightApply: false,
            foldsCellApplyIntoCount: false,
            readsCellApply: false,
            foldsScrollIntoCount: false,
            readsScrollApply: false,
            usesHeaderTitle: false,
            groupsHours: false,
            usesIdentifiersMatch: false,
            dismissesChat: false,
            posts: false,
            reloadsTrades: false,
            filtersDates: false,
            replacesChat: false,
            unwrapsJSON: false,
            schedulesTimer: false,
            resignsComposer: false,
            createsFreshTextField: false,
            readsUserInfo: false,
            storesHeight: false,
            usesChatTextFieldOutlet: false,
            changesComposerFrame: false,
            changesChatScroll: false,
            pageName: nil,
            invokesEndEditing: false
        )
    }

    /// Row-count call site for `numberOfRowsInSection`. The count is
    /// `comments(in:sectionKeys:section:)?.count ?? 0`. A missing
    /// section, including a negative index and `Int.max`, returns `0`.
    /// Do not clamp the section. Do not return a neighbor count. A
    /// present section whose value is not `[NSDictionary]` also
    /// returns `0`. An empty comment array returns `0` and still
    /// counts as found. Do not trim the section key. `" bike "` is
    /// not `"bike"`. Do not look up a row. Do not fold
    /// `chatRowHeightApplySchedule` or `chatCellApplySchedule` into
    /// the count. Do not call `numberOfRowsInSection` from tests. Do
    /// not load the chat table. `identifiersMatch(nil, "")` stays true
    /// and must not change the count.
    class func chatRowCountApplySchedule(
        sortedChat: NSDictionary,
        sectionKeys: [String],
        section: Int
    ) -> ChatRowCountApplySchedule {
        let key = sectionKey(sectionKeys, section: section)
        let rows = comments(in: sortedChat, sectionKeys: sectionKeys, section: section)
        let found = rows != nil
        let count = rows?.count ?? 0
        return ChatRowCountApplySchedule(
            count: count,
            section: section,
            sectionKey: key,
            commentsFound: found,
            missingSection: key == nil,
            fallbackCount: 0,
            returnsZeroOnMiss: true,
            clampsSection: false,
            usesNeighborCount: false,
            readsComments: true,
            readsSectionKey: true,
            looksUpRow: false,
            trimsKey: false,
            callsNumberOfRows: false,
            callsNumberOfSections: false,
            readsTable: false,
            readsIndexPath: false,
            measuresHeight: false,
            paintsChrome: false,
            loadsAvatar: false,
            movesHolderX: false,
            foldsHeightIntoCount: false,
            readsHeightApply: false,
            foldsCellApplyIntoCount: false,
            readsCellApply: false,
            foldsScrollIntoCount: false,
            readsScrollApply: false,
            usesHeaderTitle: false,
            groupsHours: false,
            usesIdentifiersMatch: false,
            dismissesChat: false,
            posts: false,
            reloadsTrades: false,
            filtersDates: false,
            replacesChat: false,
            unwrapsJSON: false,
            schedulesTimer: false,
            resignsComposer: false,
            createsFreshTextField: false,
            readsUserInfo: false,
            storesHeight: false,
            usesChatTextFieldOutlet: false,
            changesComposerFrame: false,
            changesChatScroll: false,
            pageName: nil,
            invokesEndEditing: false
        )
    }

    func numberOfSections(in tableView: UITableView) -> Int {
        return ChatViewController.chatSectionCountApplySchedule(
            sectionKeys: sectionKeys
        ).count
    }
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return ChatViewController.chatRowCountApplySchedule(
            sortedChat: sortedChat,
            sectionKeys: sectionKeys,
            section: section
        ).count
    }
    /// Section header height. `heightForHeaderInSection` and the header
    /// view both use this. It does not look up a title.
    class func chatSectionHeaderHeight() -> CGFloat {
        return 25
    }

    /// Header view chrome for one section. Height stays `25`. The label
    /// frame is `(20, 1, width, 23)`: width is the table width, not
    /// `width - 20`. Text color is gray `70/255`. Background is clear.
    /// Font is `sectionHeaderFont()`. Alignment is center. The title and
    /// section key come from `chatSectionHeaderTitle` for the same
    /// arguments. Do not reimplement that title. A missing section still
    /// shows a header. Do not fold this into `chatRowHeight`,
    /// `chatCellChrome`, or `chatSectionHeaderTitle`. This step does not
    /// change row height, cell chrome, hour grouping, or the title rules.
    /// It does not trim the key, read the last comment, dismiss, post,
    /// reload trades, filter dates, replace the polled chat, or unwrap JSON.
    class func chatSectionHeaderChrome(
        width: CGFloat,
        sectionKeys: [String],
        section: Int,
        sortedChat: NSDictionary,
        relativeLabel: (String?) -> String
    ) -> ChatSectionHeaderChrome {
        let header = chatSectionHeaderTitle(
            sectionKeys: sectionKeys,
            section: section,
            sortedChat: sortedChat,
            relativeLabel: relativeLabel
        )
        let height = chatSectionHeaderHeight()
        let labelHeight: CGFloat = 23
        return ChatSectionHeaderChrome(
            headerHeight: height,
            headerFrame: CGRect(x: 0, y: 0, width: width, height: height),
            labelFrame: CGRect(x: 20, y: 1, width: width, height: labelHeight),
            textColor: UIColor(red: 70.0/255, green: 70.0/255, blue: 70.0/255, alpha: 1.0),
            backgroundColor: UIColor(red: 0, green: 0, blue: 0, alpha: 0),
            font: sectionHeaderFont(),
            title: header.title,
            sectionKey: header.sectionKey,
            textAlignment: .center,
            skipsMissingSection: false,
            usesSectionHeaderTitle: true,
            hardcodesWidth: false,
            hardcodesFont: false,
            hardcodesTitle: false,
            changesTitleRules: false,
            changesRowHeight: false,
            changesCellChrome: false,
            groupsHours: false,
            readsLastComment: false,
            trimsKey: false,
            usesIdentifiersMatch: false,
            dismissesChat: false,
            posts: false,
            reloadsTrades: false,
            filtersDates: false,
            replacesChat: false,
            unwrapsJSON: false
        )
    }

    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat{
        return ChatViewController.chatSectionHeaderHeight()
    }
    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView?{
        let chrome = ChatViewController.chatSectionHeaderChrome(
            width: tableView.frame.size.width,
            sectionKeys: sectionKeys,
            section: section,
            sortedChat: sortedChat,
            relativeLabel: { date in
                return ChatViewController.chatHeaderRelativeLabel(fromISO: date)
            }
        )
        let view = UIView(frame: chrome.headerFrame)
        let label = UILabel(frame: chrome.labelFrame)
        label.textColor = chrome.textColor
        label.backgroundColor = chrome.backgroundColor
        label.font = chrome.font
        label.text = chrome.title
        label.textAlignment = chrome.textAlignment
        view.addSubview(label)
        return view
    }
    /// Row height for one chat comment. A missing comment returns `100`
    /// and does not measure. A present comment, including one whose
    /// message is missing or not a string, returns `messageRowHeight`
    /// for the raw `message` object. Width and font come from the
    /// dequeued cell at the call site. Do not hardcode them. Do not
    /// return `100` for a present comment. Do not trim. `" "`, `"\n"`,
    /// `"\t"`, and `"0"` stay strings. A number, bool, `NSNull`, array,
    /// or dictionary is not a string. The `as! ChatTableViewCell` cast
    /// stays in `heightForRowAt`. Do not fold this into `chatCellChrome`
    /// (`changesRowHeight` stays false), `chatHourSections`, or
    /// `chatSectionHeaderTitle`. `layoutHeight` stays extra `30` and
    /// scale `1.3`. This step does not change cell chrome, group hours,
    /// dismiss, post, reload trades, filter dates, replace the polled
    /// chat, or unwrap JSON.
    class func chatRowHeight(
        comment: NSDictionary?,
        width: CGFloat,
        font: UIFont?
    ) -> ChatRowHeight {
        func decision(
            measuresMessage: Bool,
            usesFallbackHeight: Bool,
            height: CGFloat,
            measuredText: String?,
            usesCellMetrics: Bool
        ) -> ChatRowHeight {
            return ChatRowHeight(
                measuresMessage: measuresMessage,
                usesFallbackHeight: usesFallbackHeight,
                height: height,
                width: width,
                measuredText: measuredText,
                usesCellMetrics: usesCellMetrics,
                hardcodesWidth: false,
                hardcodesFont: false,
                returnsFallbackForPresentComment: false,
                movesCellCast: false,
                changesCellChrome: false,
                groupsHours: false,
                usesHeaderTitle: false,
                trimsMessage: false,
                usesIdentifiersMatch: false,
                dismissesChat: false,
                posts: false,
                reloadsTrades: false,
                filtersDates: false,
                replacesChat: false,
                unwrapsJSON: false
            )
        }
        guard let comment = comment else {
            return decision(
                measuresMessage: false,
                usesFallbackHeight: true,
                height: 100.0,
                measuredText: nil,
                usesCellMetrics: false
            )
        }
        let raw = comment.object(forKey: "message")
        return decision(
            measuresMessage: true,
            usesFallbackHeight: false,
            height: ChatViewController.messageRowHeight(width: width, font: font, message: raw),
            measuredText: raw as? String,
            usesCellMetrics: true
        )
    }

    /// Row-height call site for `heightForRowAt`. The table still
    /// dequeues `chatCell` before the lookup. A present comment
    /// measures with that cell's `messageText.frame.width` and
    /// `messageText.font` through `chatRowHeight`. A missing comment
    /// passes width `0` and font `nil` and must not read the label.
    /// Fallback height stays `100`. A present comment does not return
    /// `100`. `" hello "` is not trimmed. Do not paint chrome. Do not
    /// load an avatar. Do not move holder x. Do not fold
    /// `chatCellApplySchedule` into the height. Do not look up the row
    /// here. `readsCommentLookup` stays false. Do not call
    /// `heightForRowAt` from tests. Do not dequeue from this helper.
    /// `identifiersMatch(nil, "")` stays true and must not change the
    /// measured text.
    class func chatRowHeightApplySchedule(
        comment: NSDictionary?,
        cellWidth: CGFloat,
        cellFont: UIFont?
    ) -> ChatRowHeightApplySchedule {
        let present = comment != nil
        let width: CGFloat = present ? cellWidth : 0
        let font: UIFont? = present ? cellFont : nil
        let row = chatRowHeight(comment: comment, width: width, font: font)
        return ChatRowHeightApplySchedule(
            measuresMessage: row.measuresMessage,
            usesFallbackHeight: row.usesFallbackHeight,
            height: row.height,
            width: row.width,
            font: font,
            measuredText: row.measuredText,
            usesCellMetrics: row.usesCellMetrics,
            readsCellLabel: present,
            readsCellWidth: present,
            readsCellFont: present,
            ignoresCellMetricsOnMiss: true,
            fallbackHeight: 100,
            hardcodesWidth: false,
            hardcodesFont: false,
            returnsFallbackForPresentComment: false,
            dequeuesCell: false,
            callsHeightForRow: false,
            readsIndexPath: false,
            readsSortedChat: false,
            readsCommentLookup: false,
            readsTable: false,
            paintsChrome: false,
            loadsAvatar: false,
            movesHolderX: false,
            foldsCellApplyIntoHeight: false,
            readsCellApply: false,
            foldsScrollIntoHeight: false,
            readsScrollApply: false,
            changesCellChrome: false,
            changesRowHeight: false,
            groupsHours: false,
            usesHeaderTitle: false,
            trimsMessage: false,
            usesIdentifiersMatch: false,
            dismissesChat: false,
            posts: false,
            reloadsTrades: false,
            filtersDates: false,
            replacesChat: false,
            unwrapsJSON: false,
            schedulesTimer: false,
            resignsComposer: false,
            createsFreshTextField: false,
            readsUserInfo: false,
            storesHeight: false,
            usesChatTextFieldOutlet: false,
            changesComposerFrame: false,
            changesChatScroll: false,
            pageName: nil,
            invokesEndEditing: false
        )
    }

    func tableView(_ tableView: UITableView, heightForRowAt indexPath: IndexPath) -> CGFloat{
        let cell = tableView.dequeueReusableCell(withIdentifier: "chatCell") as! ChatTableViewCell
        let data = ChatViewController.comment(
            in: sortedChat,
            sectionKeys: sectionKeys,
            section: indexPath.section,
            row: indexPath.row
        )
        // Measure only through the height schedule. A missing comment
        // must not read the cell label. Do not dequeue from the
        // schedule. Do not paint chrome from this height.
        var cellWidth: CGFloat = 0
        var cellFont: UIFont? = nil
        if data != nil {
            cellWidth = cell.messageText.frame.width
            cellFont = cell.messageText.font
        }
        return ChatViewController.chatRowHeightApplySchedule(
            comment: data,
            cellWidth: cellWidth,
            cellFont: cellFont
        ).height
    }

    /// Bubble chrome for one chat row. A missing comment applies nothing.
    /// When a comment exists, the name starts as `youLabel` (localized
    /// "You" at the call site). The message is `as? String ?? ""`. Own vs
    /// other uses `idsMatch`. A nil viewer is not the author of `""`. Do
    /// not trim. `" "` matches only `" "`. Do not use `identifiersMatch`.
    /// An own message uses the raw `userNick` (nil stays nil), left
    /// alignment, white text, `appMainColor`, the left image, and
    /// `origin.x = 121`. An other message keeps `youLabel`, right
    /// alignment, dark gray text, gray `0.9`, the right image, and
    /// `origin.x = 182`. Do not swap those positions. Do not look up a
    /// peer nick. Do not build the image URL here. Do not fold this into
    /// `chatHourSections`, `chatSectionHeaderTitle`, or `messageRowHeight`.
    /// This step does not change the row height, dismiss, post, reload
    /// trades, filter dates, replace the polled chat, or unwrap JSON.
    class func chatCellChrome(
        comment: NSDictionary?,
        viewerId: String?,
        userNick: String?,
        youLabel: String
    ) -> ChatCellChrome {
        func decision(
            appliesChrome: Bool,
            nameText: String?,
            messageText: String,
            authorId: String,
            isOwnMessage: Bool,
            nameAlignment: NSTextAlignment,
            messageAlignment: NSTextAlignment,
            bubbleColor: UIColor,
            messageColor: UIColor,
            showsLeftImage: Bool,
            showsRightImage: Bool,
            imageUserId: String,
            holderOriginX: CGFloat
        ) -> ChatCellChrome {
            return ChatCellChrome(
                appliesChrome: appliesChrome,
                nameText: nameText,
                messageText: messageText,
                authorId: authorId,
                isOwnMessage: isOwnMessage,
                nameAlignment: nameAlignment,
                messageAlignment: messageAlignment,
                bubbleColor: bubbleColor,
                messageColor: messageColor,
                showsLeftImage: showsLeftImage,
                showsRightImage: showsRightImage,
                imageUserId: imageUserId,
                holderOriginX: holderOriginX,
                looksUpPeerNick: false,
                trimsAuthor: false,
                trimsMessage: false,
                usesIdentifiersMatch: false,
                buildsImageURL: false,
                changesRowHeight: false,
                groupsHours: false,
                usesHeaderTitle: false,
                dismissesChat: false,
                posts: false,
                reloadsTrades: false,
                filtersDates: false,
                replacesChat: false,
                unwrapsJSON: false
            )
        }
        guard let comment = comment else {
            return decision(
                appliesChrome: false,
                nameText: nil,
                messageText: "",
                authorId: "",
                isOwnMessage: false,
                nameAlignment: .left,
                messageAlignment: .left,
                bubbleColor: UIColor.clear,
                messageColor: UIColor.clear,
                showsLeftImage: false,
                showsRightImage: false,
                imageUserId: "",
                holderOriginX: 0
            )
        }
        let message = comment.object(forKey: "message") as? String ?? ""
        let authorId = ChatMessageOwnershipPolicy.authorId(comment.object(forKey: "user_id"))
        let own = ChatMessageOwnershipPolicy.isOwnMessage(authorId: authorId, viewerId: viewerId)
        if own {
            return decision(
                appliesChrome: true,
                nameText: userNick,
                messageText: message,
                authorId: authorId,
                isOwnMessage: true,
                nameAlignment: .left,
                messageAlignment: .left,
                bubbleColor: HulaConstants.appMainColor,
                messageColor: UIColor.white,
                showsLeftImage: true,
                showsRightImage: false,
                imageUserId: authorId,
                holderOriginX: 121
            )
        }
        return decision(
            appliesChrome: true,
            nameText: youLabel,
            messageText: message,
            authorId: authorId,
            isOwnMessage: false,
            nameAlignment: .right,
            messageAlignment: .right,
            bubbleColor: UIColor(red: 0.9, green: 0.9, blue: 0.9, alpha: 1),
            messageColor: UIColor.darkGray,
            showsLeftImage: false,
            showsRightImage: true,
            imageUserId: authorId,
            holderOriginX: 182
        )
    }

    /// Avatar URL after `chatCellChrome`. The left image loads only when
    /// `appliesChrome` and `showsLeftImage`. The right image loads only
    /// when `appliesChrome` and `showsRightImage`. Each side calls
    /// `CommonUtils.sharedInstance.userImageURL(userId:)`, which is the
    /// static `userImageURL` or `""`. That static URL goes through
    /// `encodedPathSegment`, so a nil, blank, or whitespace id becomes
    /// `""`. The stored `imageUserId` is not trimmed, and nil stays nil.
    /// One side is enough. Both sides load the same URL once each; they
    /// do not concatenate it. An empty URL still loads. `chatCellChrome`
    /// keeps `trimsAuthor` false and `buildsImageURL` false. Do not fold
    /// this URL into `chatDataScroll` or into the own-message comparison.
    /// Do not change holder x `121` or `182`. Do not change the scroll
    /// triggers. Do not use `identifiersMatch`. Do not route through
    /// `noProductThumb`, `productImageURL`, or `getThumbFor`. This step
    /// does not hide the image views, move the bubble, scroll, resign
    /// first responder, or start a timer. The resign is `chatEndEditing`.
    /// Do not fold that helper in here. Do not load an avatar from it.
    class func chatCellAvatar(
        appliesChrome: Bool,
        showsLeftImage: Bool,
        showsRightImage: Bool,
        imageUserId: String?
    ) -> ChatCellAvatar {
        let loadsLeftImage = appliesChrome && showsLeftImage
        let loadsRightImage = appliesChrome && showsRightImage
        let loadsAnyImage = loadsLeftImage || loadsRightImage
        var leftImageURL: String? = nil
        var rightImageURL: String? = nil
        if loadsLeftImage {
            leftImageURL = CommonUtils.sharedInstance.userImageURL(userId: imageUserId)
        }
        if loadsRightImage {
            rightImageURL = CommonUtils.sharedInstance.userImageURL(userId: imageUserId)
        }
        let staticImageURL: String? = loadsAnyImage
            ? CommonUtils.userImageURL(apiBase: HulaConstants.apiURL, userId: imageUserId)
            : nil
        let encodedUserId: String? = loadsAnyImage
            ? CommonUtils.encodedPathSegment(imageUserId)
            : nil
        return ChatCellAvatar(
            loadsLeftImage: loadsLeftImage,
            loadsRightImage: loadsRightImage,
            loadsAnyImage: loadsAnyImage,
            loadsBothImages: loadsLeftImage && loadsRightImage,
            requiresBothSides: false,
            skipsEmptyURL: false,
            leftImageURL: leftImageURL,
            rightImageURL: rightImageURL,
            imageUserId: imageUserId,
            encodedUserId: encodedUserId,
            staticImageURL: staticImageURL,
            usesEmptyFallback: loadsAnyImage && staticImageURL == nil,
            buildsImageURL: loadsAnyImage,
            usesInstanceUserImageURL: loadsAnyImage,
            usesStaticUserImageURL: loadsAnyImage,
            usesEncodedPathSegment: loadsAnyImage,
            encodesWhenIdle: false,
            trimsImageUserId: false,
            decodesFirst: false,
            lowercasesUserId: false,
            stacksImages: false,
            usesNoProductThumb: false,
            usesProductImageURL: false,
            usesThumb: false,
            usesIdentifiersMatch: false,
            comparesViewer: false,
            changesHolderOrigin: false,
            changesCellChrome: false,
            changesChatScroll: false,
            scrollsChat: false,
            restoresChatOffset: false,
            invokesImageLoad: false,
            readsTable: false,
            readsContentOffset: false,
            invokesEndEditing: false,
            schedulesTimer: false,
            invalidatesTimer: false,
            recordsAnalytics: false,
            pageName: nil,
            observesOrientation: false,
            changesComposerFrame: false,
            readsKeyboardHeight: false,
            changesKeyboardLift: false,
            dismissesChat: false,
            reloadsTrades: false,
            posts: false,
            filtersDates: false,
            replacesChat: false,
            unwrapsJSON: false,
            groupsHours: false,
            usesHeaderTitle: false,
            changesRowHeight: false,
            trimsMessage: false,
            looksUpPeerNick: false
        )
    }

    /// Cell apply schedule for `cellForRowAt`. Text, alignment, colors,
    /// image visibility, and holder x run only when
    /// `chatCellChrome.appliesChrome`. Avatar loads run only when
    /// `chatCellAvatar` says that side loads. A missing comment applies
    /// nothing and loads nothing. The chrome decision for a missing
    /// comment still reports message `""`, alignment `.left`, clear
    /// colors, and holder x `0`; those values are not written.
    /// `holderOriginX` stays nil until chrome applies, then `121` for an
    /// own message and `182` for another. Do not swap those positions.
    /// Do not stack them. `" hello "` is not trimmed. `" bike "` is not
    /// trimmed on the stored id. The URL still goes through
    /// `chatCellAvatar`, so `" bike "` loads `users/bike/image` and an
    /// empty URL still loads. `skipsEmptyURL` stays false.
    /// `chatCellChrome.buildsImageURL` stays false. Do not fold
    /// `chatDataScrollApplySchedule` into this helper. A quiet refresh
    /// and a shrink from 3 to 1 do not paint a cell.
    /// `foldsScrollIntoCell` and `readsScrollApply` stay false. Do not
    /// look up the row here. `readsCommentLookup` stays false. Do not
    /// call `cellForRowAt` from tests. Do not dequeue a cell.
    /// `identifiersMatch(nil, "")` stays true and must not make a nil
    /// viewer the author of `""`.
    class func chatCellApplySchedule(
        comment: NSDictionary?,
        viewerId: String?,
        userNick: String?,
        youLabel: String
    ) -> ChatCellApplySchedule {
        let chrome = chatCellChrome(
            comment: comment,
            viewerId: viewerId,
            userNick: userNick,
            youLabel: youLabel
        )
        let avatar = chatCellAvatar(
            appliesChrome: chrome.appliesChrome,
            showsLeftImage: chrome.showsLeftImage,
            showsRightImage: chrome.showsRightImage,
            imageUserId: chrome.imageUserId
        )
        let applies = chrome.appliesChrome
        var appliedName: String? = nil
        var appliedMessage: String? = nil
        var appliedNameAlignment: NSTextAlignment? = nil
        var appliedMessageAlignment: NSTextAlignment? = nil
        var appliedBubble: UIColor? = nil
        var appliedMessageColor: UIColor? = nil
        var hidesLeft: Bool? = nil
        var hidesRight: Bool? = nil
        var appliedX: CGFloat? = nil
        if applies {
            appliedName = chrome.nameText
            appliedMessage = chrome.messageText
            appliedNameAlignment = chrome.nameAlignment
            appliedMessageAlignment = chrome.messageAlignment
            appliedBubble = chrome.bubbleColor
            appliedMessageColor = chrome.messageColor
            hidesLeft = !chrome.showsLeftImage
            hidesRight = !chrome.showsRightImage
            appliedX = chrome.holderOriginX
        }
        return ChatCellApplySchedule(
            appliesChrome: applies,
            appliesText: applies,
            appliesAlignment: applies,
            appliesColors: applies,
            appliesImageVisibility: applies,
            appliesHolderX: applies,
            appliesOutsideAvatar: applies,
            loadsAvatarInsideApply: applies && avatar.loadsAnyImage,
            hopsLoadToMain: false,
            loadsLeftImage: avatar.loadsLeftImage,
            loadsRightImage: avatar.loadsRightImage,
            loadsAnyImage: avatar.loadsAnyImage,
            loadsBothImages: avatar.loadsBothImages,
            requiresBothSides: false,
            skipsEmptyURL: false,
            isOwnMessage: chrome.isOwnMessage,
            nameText: appliedName,
            messageText: appliedMessage,
            authorId: chrome.authorId,
            imageUserId: chrome.imageUserId,
            youLabel: youLabel,
            userNick: userNick,
            nameAlignment: appliedNameAlignment,
            messageAlignment: appliedMessageAlignment,
            bubbleColor: appliedBubble,
            messageColor: appliedMessageColor,
            showsLeftImage: chrome.showsLeftImage,
            showsRightImage: chrome.showsRightImage,
            hidesLeftImage: hidesLeft,
            hidesRightImage: hidesRight,
            holderOriginX: appliedX,
            leftImageURL: avatar.leftImageURL,
            rightImageURL: avatar.rightImageURL,
            encodedUserId: avatar.encodedUserId,
            staticImageURL: avatar.staticImageURL,
            usesEmptyFallback: avatar.usesEmptyFallback,
            buildsImageURL: avatar.buildsImageURL,
            chromeBuildsImageURL: chrome.buildsImageURL,
            usesInstanceUserImageURL: avatar.usesInstanceUserImageURL,
            usesStaticUserImageURL: avatar.usesStaticUserImageURL,
            usesEncodedPathSegment: avatar.usesEncodedPathSegment,
            encodesWhenIdle: false,
            trimsImageUserId: false,
            trimsMessage: false,
            trimsAuthor: false,
            trimsNick: false,
            trimsYouLabel: false,
            looksUpPeerNick: false,
            usesIdentifiersMatch: false,
            swapsHolderX: false,
            stacksHolder: false,
            hardcodesHolderX: false,
            dequeuesCell: false,
            callsCellForRow: false,
            readsIndexPath: false,
            readsSortedChat: false,
            readsCommentLookup: false,
            readsTable: false,
            foldsScrollIntoCell: false,
            readsScrollApply: false,
            changesChatScroll: false,
            scrollsChat: false,
            changesCellChrome: false,
            changesRowHeight: false,
            groupsHours: false,
            usesHeaderTitle: false,
            dismissesChat: false,
            posts: false,
            reloadsTrades: false,
            filtersDates: false,
            replacesChat: false,
            unwrapsJSON: false,
            schedulesTimer: false,
            resignsComposer: false,
            createsFreshTextField: false,
            readsUserInfo: false,
            storesHeight: false,
            usesChatTextFieldOutlet: false,
            changesComposerFrame: false,
            pageName: nil,
            invokesEndEditing: false,
            loadsAvatar: avatar.loadsAnyImage
        )
    }
    
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        let cell = tableView.dequeueReusableCell(withIdentifier: "chatCell") as! ChatTableViewCell
        
        let data = ChatViewController.comment(
            in: sortedChat,
            sectionKeys: sectionKeys,
            section: indexPath.section,
            row: indexPath.row
        )
        // Paint and load only through the apply schedule. A missing
        // comment leaves the reused cell alone. Do not fold the scroll
        // hop into this row. Do not dequeue from the schedule.
        let applied = ChatViewController.chatCellApplySchedule(
            comment: data,
            viewerId: HulaUser.sharedInstance.userId,
            userNick: HulaUser.sharedInstance.userNick,
            youLabel: NSLocalizedString("You", comment: "")
        )
        if applied.appliesChrome {
            if applied.appliesText {
                cell.userNameLabel.text = applied.nameText
                if let message = applied.messageText {
                    cell.messageText.text = message
                }
            }
            if applied.appliesAlignment,
                let nameAlignment = applied.nameAlignment,
                let messageAlignment = applied.messageAlignment {
                cell.userNameLabel.textAlignment = nameAlignment
                cell.messageText.textAlignment = messageAlignment
            }
            if applied.appliesColors,
                let bubbleColor = applied.bubbleColor,
                let messageColor = applied.messageColor {
                cell.mainHolder.backgroundColor = bubbleColor
                cell.messageText.textColor = messageColor
            }
            if applied.appliesImageVisibility,
                let hidesLeft = applied.hidesLeftImage,
                let hidesRight = applied.hidesRightImage {
                cell.leftUserImage.isHidden = hidesLeft
                cell.rightUserImage.isHidden = hidesRight
            }
            if applied.loadsLeftImage, let leftURL = applied.leftImageURL {
                cell.leftUserImage.loadImageFromURL(urlString: leftURL)
            }
            if applied.loadsRightImage, let rightURL = applied.rightImageURL {
                cell.rightUserImage.loadImageFromURL(urlString: rightURL)
            }
            if applied.appliesHolderX, let originX = applied.holderOriginX {
                cell.mainHolder.frame.origin.x = originX
            }
        }
        return cell
    }
}

/// Chat poll decision. `replacesChat` is true only for an ok dictionary
/// array after a real request URL. The returned `chat` is that array, or
/// the seed when the response does not apply. `updatesData` follows the
/// replace. This step does not filter dates, clear the composer, or unwrap
/// JSON.
struct ChatRefreshReplacement {
    let tradeId: String
    let requestsChat: Bool
    let requestURL: String?
    let replacesChat: Bool
    let chat: [NSDictionary]
    let updatesData: Bool
    let filtersDates: Bool
    let clearsTextField: Bool
    let unwrapsJSON: Bool
}

/// Poll apply schedule. `hopsReplaceToMain`, `replacesOnMain`, and
/// `updatesOnMain` follow `replacesChat`. `updateForze` is the `forze`
/// argument, including `false`. `hardcodesForze` stays false.
/// `appliesForze` is that hop, so a forwarded `true` still does not update
/// when the body does not replace. `readsRefreshForze` and
/// `foldsSendIntoPoll` stay false. `dismissesChat`,
/// `hopsDismissIntoReplace`, and `readsOrientation` stay false: the
/// orientation dismiss is outside this hop and
/// `shouldAutoDismissForOrientation` stays false. This step does not clear
/// the composer, post, reload trades, filter dates, unwrap JSON, or append
/// to the seed.
struct ChatRefreshApplySchedule {
    let tradeId: String
    let requestsChat: Bool
    let requestURL: String?
    let replacesChat: Bool
    let chat: [NSDictionary]
    let updatesData: Bool
    let hopsReplaceToMain: Bool
    let replacesOnMain: Bool
    let updatesOnMain: Bool
    let forze: Bool
    let updateForze: Bool
    let hardcodesForze: Bool
    let appliesForze: Bool
    let readsRefreshForze: Bool
    let foldsSendIntoPoll: Bool
    let clearsTextField: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let dismissesChat: Bool
    let hopsDismissIntoReplace: Bool
    let readsOrientation: Bool
    let filtersDates: Bool
    let unwrapsJSON: Bool
    let usesIdentifiersMatch: Bool
    let trimsTradeId: Bool
    let resignsComposer: Bool
    let createsFreshTextField: Bool
    let readsUserInfo: Bool
    let storesHeight: Bool
    let usesChatTextFieldOutlet: Bool
    let schedulesTimer: Bool
    let loadsAvatar: Bool
    let changesChatScroll: Bool
    let changesComposerFrame: Bool
    let pageName: String?
    let invokesEndEditing: Bool
    let stacksReplace: Bool
}

enum ChatSendSchedulePhase {
    case preflight
    case callback
}

/// Send callback schedule. Preflight ignores the passed status and body.
/// `returnsBeforePost` is true when the send does not post, including a
/// length alert. `reloadsTrades` is false on preflight even when `posts`
/// is true. On the callback, `hopsClearToMain` follows `clearsTextField`
/// and `refreshForze` is that same hop. `readsRefreshesChat` stays false.
/// On the callback, `reloadOutsideHop` follows `posts`. `hopsReloadToMain` stays false.
/// `reloadRefreshesChat` and `dismissesChat` stay false. This step does
/// not replace the polled array, filter dates, unwrap JSON, resign, or
/// read a keyboard frame.
struct ChatSendCallbackSchedule {
    let phaseName: String
    let isPreflight: Bool
    let isCallback: Bool
    let tradeId: String
    let draft: String
    let message: String?
    let showsLengthAlert: Bool
    let posts: Bool
    let requestURL: String?
    let postString: String?
    let returnsBeforePost: Bool
    let entersCallback: Bool
    let forcesPreflightHTTPFailure: Bool
    let forcesPreflightNilJSON: Bool
    let ignoresPassedHTTPStatus: Bool
    let ignoresPassedJSON: Bool
    let readsPassedHTTPStatus: Bool
    let readsPassedJSON: Bool
    let clearsTextField: Bool
    let readsClearsTextField: Bool
    let readsRefreshesChat: Bool
    let clearRefreshesChat: Bool
    let hopsClearToMain: Bool
    let clearsOnMain: Bool
    let refreshesOnMain: Bool
    let refreshForze: Bool
    let keptDraft: String
    let reloadOutsideHop: Bool
    let hopsReloadToMain: Bool
    let reloadsTrades: Bool
    let reloadRefreshesChat: Bool
    let foldsReloadIntoClear: Bool
    let dismissesChat: Bool
    let waitsForReload: Bool
    let requiresReloadSuccess: Bool
    let replacesChat: Bool
    let filtersDates: Bool
    let unwrapsJSON: Bool
    let usesIdentifiersMatch: Bool
    let trimsTradeId: Bool
    let trimsBeforeLengthCount: Bool
    let trimsComposer: Bool
    let resignsComposer: Bool
    let createsFreshTextField: Bool
    let readsUserInfo: Bool
    let storesHeight: Bool
    let usesChatTextFieldOutlet: Bool
    let schedulesTimer: Bool
    let loadsAvatar: Bool
    let changesChatScroll: Bool
    let changesComposerFrame: Bool
    let pageName: String?
    let invokesEndEditing: Bool
    let stacksClear: Bool
}

/// Send decision. `posts` requires a validated message and a real chat URL.
/// `clearsTextField` and `refreshesChat` are true only for an ok dictionary
/// after that post. The returned `keptDraft` is empty when the composer
/// clears, otherwise the original draft, including surrounding spaces.
/// This step does not replace the chat array, filter dates, or unwrap JSON.
struct ChatSendClear {
    let tradeId: String
    let draft: String
    let message: String?
    let showsLengthAlert: Bool
    let posts: Bool
    let requestURL: String?
    let postString: String?
    let clearsTextField: Bool
    let refreshesChat: Bool
    let keptDraft: String
    let replacesChat: Bool
    let filtersDates: Bool
    let unwrapsJSON: Bool
}

/// Trade reload after a chat POST. `reloadsTrades` is true only when the
/// send posts, including when `clearsTextField` is false. This step does
/// not dismiss the chat, refresh the thread, replace the polled array,
/// filter dates, or unwrap JSON.
struct ChatSendTradeReload {
    let tradeId: String
    let draft: String
    let showsLengthAlert: Bool
    let posts: Bool
    let requestURL: String?
    let clearsTextField: Bool
    let reloadsTrades: Bool
    let keptDraft: String
    let dismissesChat: Bool
    let refreshesChat: Bool
    let replacesChat: Bool
    let filtersDates: Bool
    let unwrapsJSON: Bool
}

/// Close button. `reloadsTrades` and `dismissesChat` are both true with no
/// post, dictionary, or length check. `waitsForReload` and
/// `requiresReloadSuccess` stay false: dismiss is scheduled outside the
/// `getTrades` callback. This step does not clear the composer, post,
/// refresh the thread, replace the polled array, filter dates, or unwrap
/// JSON. `requestURL` and `postString` stay nil.
struct ChatCloseDismiss {
    let tradeId: String
    let draft: String
    let showsLengthAlert: Bool
    let posts: Bool
    let requestURL: String?
    let postString: String?
    let clearsTextField: Bool
    let reloadsTrades: Bool
    let keptDraft: String
    let dismissesChat: Bool
    let waitsForReload: Bool
    let requiresReloadSuccess: Bool
    let refreshesChat: Bool
    let replacesChat: Bool
    let filtersDates: Bool
    let unwrapsJSON: Bool
}

/// Hour sections built by `updateData`. `sectionKeys` are raw
/// `chatDateSectionKey` prefixes in first-seen order. A repeated prefix
/// appends to that bucket. `readsLastMessageDate`, `trimsDate`,
/// `sortsKeys`, `usesHeaderTitle`, `dismissesChat`, `posts`,
/// `reloadsTrades`, `filtersDates`, `replacesChat`, and `unwrapsJSON`
/// stay false. Do not fold this into `chatSectionHeaderTitle`.
struct ChatHourSections {
    let sectionKeys: [String]
    let sortedChat: NSMutableDictionary
    let skippedCount: Int
    let appendedToExisting: Bool
    let readsLastMessageDate: Bool
    let trimsDate: Bool
    let sortsKeys: Bool
    let usesHeaderTitle: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
}

/// Section header title. `title` is the raw section key unless the first
/// comment has a string date and the relative label is non-empty. A missing
/// section uses `""`. `readsLastComment`, `trimsKey`, `dismissesChat`,
/// `posts`, `reloadsTrades`, `filtersDates`, `replacesChat`, and
/// `unwrapsJSON` stay false. Do not fold this into `chatCloseDismiss`.
struct ChatSectionHeaderTitle {
    let sectionKey: String
    let title: String
    let dateText: String?
    let commentCount: Int
    let usesRelativeDate: Bool
    let readFirstComment: Bool
    let readsLastComment: Bool
    let trimsKey: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
}

/// Chat row chrome. A missing comment leaves `appliesChrome` false. An own
/// message uses the raw nick, left alignment, white text, `appMainColor`,
/// the left image, and x = 121. An other message keeps `youLabel`, right
/// alignment, dark gray text, gray 0.9, the right image, and x = 182.
/// `looksUpPeerNick`, `trimsAuthor`, `trimsMessage`, `usesIdentifiersMatch`,
/// `buildsImageURL`, `changesRowHeight`, `groupsHours`, `usesHeaderTitle`,
/// `dismissesChat`, `posts`, `reloadsTrades`, `filtersDates`,
/// `replacesChat`, and `unwrapsJSON` stay false. Do not fold this into
/// `chatHourSections` or `chatSectionHeaderTitle`.
struct ChatCellChrome {
    let appliesChrome: Bool
    let nameText: String?
    let messageText: String
    let authorId: String
    let isOwnMessage: Bool
    let nameAlignment: NSTextAlignment
    let messageAlignment: NSTextAlignment
    let bubbleColor: UIColor
    let messageColor: UIColor
    let showsLeftImage: Bool
    let showsRightImage: Bool
    let imageUserId: String
    let holderOriginX: CGFloat
    let looksUpPeerNick: Bool
    let trimsAuthor: Bool
    let trimsMessage: Bool
    let usesIdentifiersMatch: Bool
    let buildsImageURL: Bool
    let changesRowHeight: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
}

/// Chat row height. A missing comment uses the fallback `100` and does
/// not measure. A present comment measures the raw message with the
/// passed width and font via `messageRowHeight` (extra 30, scale 1.3).
/// A missing or non-string message still measures; it does not return
/// `100`. `hardcodesWidth`, `hardcodesFont`,
/// `returnsFallbackForPresentComment`, `movesCellCast`,
/// `changesCellChrome`, `groupsHours`, `usesHeaderTitle`,
/// `trimsMessage`, `usesIdentifiersMatch`, `dismissesChat`, `posts`,
/// `reloadsTrades`, `filtersDates`, `replacesChat`, and `unwrapsJSON`
/// stay false. Do not fold this into `chatCellChrome`.
struct ChatRowHeight {
    let measuresMessage: Bool
    let usesFallbackHeight: Bool
    let height: CGFloat
    let width: CGFloat
    let measuredText: String?
    let usesCellMetrics: Bool
    let hardcodesWidth: Bool
    let hardcodesFont: Bool
    let returnsFallbackForPresentComment: Bool
    let movesCellCast: Bool
    let changesCellChrome: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let trimsMessage: Bool
    let usesIdentifiersMatch: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
}

/// Row-height call site. A present comment measures with the dequeued
/// cell's `messageText` width and font. A missing comment uses width
/// `0`, font `nil`, and fallback height `100`, and does not read the
/// label. A present comment does not return `100`. `" hello "` is not
/// trimmed. Do not paint chrome, load an avatar, or move holder x.
/// Do not fold `chatCellApplySchedule` into the height. Do not
/// dequeue. Do not call `heightForRowAt` from tests.
struct ChatRowHeightApplySchedule {
    let measuresMessage: Bool
    let usesFallbackHeight: Bool
    let height: CGFloat
    let width: CGFloat
    let font: UIFont?
    let measuredText: String?
    let usesCellMetrics: Bool
    let readsCellLabel: Bool
    let readsCellWidth: Bool
    let readsCellFont: Bool
    let ignoresCellMetricsOnMiss: Bool
    let fallbackHeight: CGFloat
    let hardcodesWidth: Bool
    let hardcodesFont: Bool
    let returnsFallbackForPresentComment: Bool
    let dequeuesCell: Bool
    let callsHeightForRow: Bool
    let readsIndexPath: Bool
    let readsSortedChat: Bool
    let readsCommentLookup: Bool
    let readsTable: Bool
    let paintsChrome: Bool
    let loadsAvatar: Bool
    let movesHolderX: Bool
    let foldsCellApplyIntoHeight: Bool
    let readsCellApply: Bool
    let foldsScrollIntoHeight: Bool
    let readsScrollApply: Bool
    let changesCellChrome: Bool
    let changesRowHeight: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let trimsMessage: Bool
    let usesIdentifiersMatch: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
    let schedulesTimer: Bool
    let resignsComposer: Bool
    let createsFreshTextField: Bool
    let readsUserInfo: Bool
    let storesHeight: Bool
    let usesChatTextFieldOutlet: Bool
    let changesComposerFrame: Bool
    let changesChatScroll: Bool
    let pageName: String?
    let invokesEndEditing: Bool
}

/// Section count call site. `numberOfSections` stays
/// `sectionKeys.count`. Do not count comments or `sortedChat` keys.
/// Duplicate keys still count as separate sections. Do not trim a
/// key. Do not call `numberOfSections` from tests. Do not load the
/// chat table.
struct ChatSectionCountApplySchedule {
    let count: Int
    let readsSectionKeys: Bool
    let readsSortedChat: Bool
    let countsComments: Bool
    let uniqueKeys: Bool
    let clampsCount: Bool
    let trimsKey: Bool
    let callsNumberOfSections: Bool
    let callsNumberOfRows: Bool
    let readsTable: Bool
    let readsIndexPath: Bool
    let measuresHeight: Bool
    let paintsChrome: Bool
    let loadsAvatar: Bool
    let movesHolderX: Bool
    let foldsHeightIntoCount: Bool
    let readsHeightApply: Bool
    let foldsCellApplyIntoCount: Bool
    let readsCellApply: Bool
    let foldsScrollIntoCount: Bool
    let readsScrollApply: Bool
    let usesHeaderTitle: Bool
    let groupsHours: Bool
    let usesIdentifiersMatch: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
    let schedulesTimer: Bool
    let resignsComposer: Bool
    let createsFreshTextField: Bool
    let readsUserInfo: Bool
    let storesHeight: Bool
    let usesChatTextFieldOutlet: Bool
    let changesComposerFrame: Bool
    let changesChatScroll: Bool
    let pageName: String?
    let invokesEndEditing: Bool
}

/// Row-count call site. The count is
/// `comments(in:sectionKeys:section:)?.count ?? 0`. A missing
/// section, including a negative index and `Int.max`, returns `0`.
/// Do not clamp the section. Do not return a neighbor count. A
/// present section whose value is not `[NSDictionary]` also returns
/// `0`. An empty comment array returns `0` and still counts as
/// found. Do not trim the section key. Do not look up a row. Do not
/// call `numberOfRowsInSection` from tests. Do not load the chat
/// table.
struct ChatRowCountApplySchedule {
    let count: Int
    let section: Int
    let sectionKey: String?
    let commentsFound: Bool
    let missingSection: Bool
    let fallbackCount: Int
    let returnsZeroOnMiss: Bool
    let clampsSection: Bool
    let usesNeighborCount: Bool
    let readsComments: Bool
    let readsSectionKey: Bool
    let looksUpRow: Bool
    let trimsKey: Bool
    let callsNumberOfRows: Bool
    let callsNumberOfSections: Bool
    let readsTable: Bool
    let readsIndexPath: Bool
    let measuresHeight: Bool
    let paintsChrome: Bool
    let loadsAvatar: Bool
    let movesHolderX: Bool
    let foldsHeightIntoCount: Bool
    let readsHeightApply: Bool
    let foldsCellApplyIntoCount: Bool
    let readsCellApply: Bool
    let foldsScrollIntoCount: Bool
    let readsScrollApply: Bool
    let usesHeaderTitle: Bool
    let groupsHours: Bool
    let usesIdentifiersMatch: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
    let schedulesTimer: Bool
    let resignsComposer: Bool
    let createsFreshTextField: Bool
    let readsUserInfo: Bool
    let storesHeight: Bool
    let usesChatTextFieldOutlet: Bool
    let changesComposerFrame: Bool
    let changesChatScroll: Bool
    let pageName: String?
    let invokesEndEditing: Bool
}

/// Section header view. Height stays `25`. The label frame is
/// `(20, 1, width, 23)` using the passed width. Text is gray `70/255`
/// on a clear background, `sectionHeaderFont()`, and center aligned.
/// `title` and `sectionKey` are `chatSectionHeaderTitle` for the same
/// section. A missing section still shows the header.
/// `skipsMissingSection`, `hardcodesWidth`, `hardcodesFont`,
/// `hardcodesTitle`, `changesTitleRules`, `changesRowHeight`,
/// `changesCellChrome`, `groupsHours`, `readsLastComment`, `trimsKey`,
/// `usesIdentifiersMatch`, `dismissesChat`, `posts`, `reloadsTrades`,
/// `filtersDates`, `replacesChat`, and `unwrapsJSON` stay false.
/// `usesSectionHeaderTitle` stays true. Do not fold this into
/// `chatRowHeight`, `chatCellChrome`, or `chatSectionHeaderTitle`.
struct ChatSectionHeaderChrome {
    let headerHeight: CGFloat
    let headerFrame: CGRect
    let labelFrame: CGRect
    let textColor: UIColor
    let backgroundColor: UIColor
    let font: UIFont
    let title: String
    let sectionKey: String
    let textAlignment: NSTextAlignment
    let skipsMissingSection: Bool
    let usesSectionHeaderTitle: Bool
    let hardcodesWidth: Bool
    let hardcodesFont: Bool
    let hardcodesTitle: Bool
    let changesTitleRules: Bool
    let changesRowHeight: Bool
    let changesCellChrome: Bool
    let groupsHours: Bool
    let readsLastComment: Bool
    let trimsKey: Bool
    let usesIdentifiersMatch: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
}

/// Composer keyboard lift. The frame origin starts at `(0, 0)` and the
/// size is the view size. `movementDistance` is `-keyboardHeight` on
/// both paths. Only `offsetsY` applies that distance, and only then is
/// `duration` `0.3`; otherwise y stays `0` and `duration` is `0.2`.
/// `animationName` stays `"animateTextField"`.
/// `beginsFromCurrentState` stays true. `usesTextField`,
/// `resignsFirstResponder`, `hardcodesKeyboardHeight`,
/// `hardcodesViewSize`, `clampsHeight`, `clampsSize`,
/// `usesCurrentOrigin`, `offsetsX`, `changesHeaderChrome`,
/// `changesRowHeight`, `changesCellChrome`, `groupsHours`,
/// `usesHeaderTitle`, `trimsMessage`, `usesIdentifiersMatch`,
/// `dismissesChat`, `posts`, `reloadsTrades`, `filtersDates`,
/// `replacesChat`, and `unwrapsJSON` stay false. Do not fold this into
/// `chatSectionHeaderChrome` or `chatKeyboardHeight`.
struct ChatKeyboardLift {
    let keyboardHeight: CGFloat
    let movementDistance: CGFloat
    let duration: Double
    let frame: CGRect
    let offsetsY: Bool
    let animationName: String
    let beginsFromCurrentState: Bool
    let usesTextField: Bool
    let resignsFirstResponder: Bool
    let hardcodesKeyboardHeight: Bool
    let hardcodesViewSize: Bool
    let clampsHeight: Bool
    let clampsSize: Bool
    let usesCurrentOrigin: Bool
    let offsetsX: Bool
    let changesHeaderChrome: Bool
    let changesRowHeight: Bool
    let changesCellChrome: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let trimsMessage: Bool
    let usesIdentifiersMatch: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
}

/// Keyboard height from `keyboardWillShow`. `storesHeight` is true only
/// when `UIKeyboardFrameEndUserInfoKey` is an `NSValue`. `height` is that
/// rect's height, including `0` and a negative height. `animatesUp` is
/// true only on that path. `readsEndFrameKey` stays true.
/// `readsBeginFrameKey`, `usesOrigin`, `usesWidth`, `clampsHeight`,
/// `usesTextField`, `resignsFirstResponder`, `changesHeaderChrome`,
/// `changesRowHeight`, `changesCellChrome`, `groupsHours`,
/// `usesHeaderTitle`, `trimsMessage`, `usesIdentifiersMatch`,
/// `dismissesChat`, `posts`, `reloadsTrades`, `filtersDates`,
/// `replacesChat`, and `unwrapsJSON` stay false. Do not fold the lift
/// frame into this value. Do not fold the appear/disappear observer
/// identity into this value.
struct ChatKeyboardHeight {
    let storesHeight: Bool
    let height: CGFloat?
    let animatesUp: Bool
    let readsEndFrameKey: Bool
    let readsBeginFrameKey: Bool
    let usesOrigin: Bool
    let usesWidth: Bool
    let clampsHeight: Bool
    let usesTextField: Bool
    let resignsFirstResponder: Bool
    let changesHeaderChrome: Bool
    let changesRowHeight: Bool
    let changesCellChrome: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let trimsMessage: Bool
    let usesIdentifiersMatch: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
}

/// `keyboardWillShow` field choice. Stores `chatKeyboardHeight`, and only
/// when `storesHeight` is true animates the composer outlet with `up`
/// equal to `animatesUp`. `usesChatTextFieldOutlet` is that store.
/// `usesPassedTextField` and `createsFreshTextField` stay false.
/// `chatKeyboardHeight.usesTextField` stays false, echoed as
/// `heightUsesTextField`. Begin editing keeps `usesChatTextFieldOutlet`
/// false. This path does not resign. A missing end frame leaves
/// `duration` at `0` and `frame` at zero. Do not fold the outlet into
/// `chatTextFieldDidBeginEditing`.
struct ChatKeyboardWillShow {
    let storesHeight: Bool
    let height: CGFloat?
    let keyboardHeight: CGFloat
    let movementDistance: CGFloat
    let duration: Double
    let frame: CGRect
    let up: Bool
    let animatesUp: Bool
    let animatesDown: Bool
    let offsetsY: Bool
    let animationName: String
    let beginsFromCurrentState: Bool
    let usesChatTextFieldOutlet: Bool
    let animatesComposerOutlet: Bool
    let usesPassedTextField: Bool
    let createsFreshTextField: Bool
    let liftUsesTextField: Bool
    let liftResignsFirstResponder: Bool
    let resignsComposer: Bool
    let resignsPassedTextField: Bool
    let resignsFreshTextField: Bool
    let routesThroughBeginEditing: Bool
    let routesThroughEndEditing: Bool
    let routesThroughDidEndEditing: Bool
    let invokesEndEditing: Bool
    let usesUpDuration: Bool
    let usesDownDuration: Bool
    let stacksLift: Bool
    let appliesMovement: Bool
    let appliesFrame: Bool
    let roundsY: Bool
    let clampsHeight: Bool
    let clampsSize: Bool
    let usesCurrentOrigin: Bool
    let offsetsX: Bool
    let hardcodesKeyboardHeight: Bool
    let hardcodesViewSize: Bool
    let readsKeyboardHeight: Bool
    let readsUserInfo: Bool
    let readsEndFrameKey: Bool
    let readsBeginFrameKey: Bool
    let usesOrigin: Bool
    let usesWidth: Bool
    let heightUsesTextField: Bool
    let usesKeyboardLift: Bool
    let changesKeyboardLift: Bool
    let loadsAvatar: Bool
    let buildsImageURL: Bool
    let invokesImageLoad: Bool
    let changesHolderOrigin: Bool
    let changesChatScroll: Bool
    let scrollsChat: Bool
    let restoresChatOffset: Bool
    let changesComposerFrame: Bool
    let addsComposerTap: Bool
    let changesCellChrome: Bool
    let changesHeaderChrome: Bool
    let changesRowHeight: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let trimsMessage: Bool
    let trimsComposer: Bool
    let readsComposerText: Bool
    let clearsComposer: Bool
    let usesIdentifiersMatch: Bool
    let comparesViewer: Bool
    let usesNoProductThumb: Bool
    let schedulesTimer: Bool
    let invalidatesTimer: Bool
    let recordsAnalytics: Bool
    let pageName: String?
    let observesOrientation: Bool
    let readsTable: Bool
    let readsContentOffset: Bool
    let readsWindow: Bool
    let readsTradeId: Bool
    let dismissesChat: Bool
    let reloadsTrades: Bool
    let posts: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
    let looksUpPeerNick: Bool
}

/// Keyboard observer around `viewWillAppear` / `viewWillDisappear`.
/// `notificationName` is `UIKeyboardWillShow`. `selector` is
/// `keyboardWillShow`. `addObject` stays nil. `removeObject` is the
/// window argument, including nil. `objectsMatch` is true only when both
/// objects are nil. `forcesMatchingObjects` stays false. There is no hide
/// observer. `schedulesTimer` and `invalidatesTimer` stay false. The
/// poll timer lives in `chatRefreshTimer`. Do not fold the lift frame
/// or the height lookup into this value.
struct ChatKeyboardObserver {
    let notificationName: NSNotification.Name
    let selector: Selector
    let addObject: AnyObject?
    let removeObject: AnyObject?
    let objectsMatch: Bool
    let addsOnAppear: Bool
    let removesOnDisappear: Bool
    let addsOnDisappear: Bool
    let removesOnAppear: Bool
    let addObjectIsNil: Bool
    let removeObjectIsWindow: Bool
    let usesWindowOnAdd: Bool
    let forcesMatchingObjects: Bool
    let rewritesNilWindow: Bool
    let hardcodesWindow: Bool
    let readsWindowFrame: Bool
    let clampsWindow: Bool
    let observesWillHide: Bool
    let observesDidShow: Bool
    let observesDidHide: Bool
    let observesWillChangeFrame: Bool
    let observesOrientation: Bool
    let removesAllObservers: Bool
    let readsUserInfo: Bool
    let storesHeight: Bool
    let animates: Bool
    let changesLift: Bool
    let schedulesTimer: Bool
    let invalidatesTimer: Bool
    let recordsAnalytics: Bool
    let changesHeaderChrome: Bool
    let changesRowHeight: Bool
    let changesCellChrome: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let trimsMessage: Bool
    let usesIdentifiersMatch: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
}

/// Which chat lifecycle method is asking for the poll timer.
/// `viewDidLoad` does not invalidate. `viewWillAppear` replaces the
/// load timer. `viewWillDisappear` invalidates and does not reschedule.
enum ChatRefreshTimerPhase {
    case didLoad
    case willAppear
    case willDisappear
}

/// Chat poll schedule. `viewDidLoad` uses interval `4`, repeats, and
/// does not invalidate. `viewWillAppear` invalidates, then uses
/// interval `10` and repeats. `viewWillDisappear` invalidates, leaves
/// `interval` nil, and does not schedule. `selector` is `refreshChat:`.
/// `userInfo` stays nil. `recordsAnalytics` stays false. Screen view
/// `chat` stays in `ChatAppearAnalytics`. `changesKeyboardObserver`
/// stays false. Do not fold this into `ChatKeyboardObserver`.
struct ChatRefreshTimer {
    let phaseName: String
    let interval: TimeInterval?
    let repeats: Bool
    let selector: Selector
    let userInfo: AnyObject?
    let schedules: Bool
    let invalidatesExisting: Bool
    let reschedules: Bool
    let registersSelector: Bool
    let passesUserInfo: Bool
    let firesImmediately: Bool
    let usesScheduledTimer: Bool
    let usesCommonModes: Bool
    let customizesTolerance: Bool
    let hardcodesTarget: Bool
    let usesLoadInterval: Bool
    let usesAppearInterval: Bool
    let recordsAnalytics: Bool
    let analyticsName: String?
    let changesKeyboardObserver: Bool
    let readsTradeId: Bool
    let trimsTradeId: Bool
    let readsWindow: Bool
    let readsUserInfo: Bool
    let storesHeight: Bool
    let animates: Bool
    let changesLift: Bool
    let changesHeaderChrome: Bool
    let changesRowHeight: Bool
    let changesCellChrome: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let trimsMessage: Bool
    let usesIdentifiersMatch: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
}

/// Which chat lifecycle method is asking whether to record the screen.
/// Only `viewWillAppear` records. Load and disappear do not.
enum ChatAppearAnalyticsPhase {
    case didLoad
    case willAppear
    case willDisappear
}

/// Chat screen view. `viewWillAppear` records page `chat` after the
/// poll reschedule. `viewDidLoad` and `viewWillDisappear` leave
/// `pageName` nil and `recordsAnalytics` false. Nil is not `""`.
/// The page is not trimmed. `chatRefreshTimer.recordsAnalytics` and
/// `chatKeyboardObserver.recordsAnalytics` stay false. This value does
/// not schedule a timer, match keyboard objects, or send the tracker
/// hit. Do not fold it into those helpers. The orientation observer
/// is `ChatOrientationObserver` and stays off this value.
struct ChatAppearAnalytics {
    let phaseName: String
    let recordsAnalytics: Bool
    let pageName: String?
    let usesChatPage: Bool
    let recordsOnLoad: Bool
    let recordsOnAppear: Bool
    let recordsOnDisappear: Bool
    let trimsPageName: Bool
    let lowercasesPageName: Bool
    let changesRefreshTimer: Bool
    let changesKeyboardObserver: Bool
    let schedulesTimer: Bool
    let invalidatesTimer: Bool
    let invokesTracker: Bool
    let requiresTracker: Bool
    let observesOrientation: Bool
    let changesAllowRotation: Bool
    let removesOrientationObserver: Bool
    let readsTradeId: Bool
    let trimsTradeId: Bool
    let readsWindow: Bool
    let readsUserInfo: Bool
    let storesHeight: Bool
    let animates: Bool
    let changesLift: Bool
    let changesHeaderChrome: Bool
    let changesRowHeight: Bool
    let changesCellChrome: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let trimsMessage: Bool
    let usesIdentifiersMatch: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
}

/// Which chat lifecycle method is asking about device orientation.
/// Only `viewDidLoad` registers. Appear and disappear do not.
enum ChatOrientationObserverPhase {
    case didLoad
    case willAppear
    case willDisappear
}

/// Chat orientation observer. `viewDidLoad` adds
/// `UIDeviceOrientationDidChange`, selector `rotated`, object nil, and
/// sets `allowRotation` true so the app mask is `.allButUpsideDown`.
/// `viewWillAppear` and `viewWillDisappear` leave `allowRotation` nil.
/// Nil is not false, and disappear does not restore `.portrait`.
/// `removesObserver` stays false on every phase, including disappear.
/// Do not pass nil to `removeObserver`. `chatAppearAnalytics` and
/// `chatKeyboardObserver` keep `observesOrientation` false. This value
/// does not call `rotated()` and does not dismiss.
struct ChatOrientationObserver {
    let phaseName: String
    let notificationName: NSNotification.Name
    let selector: Selector
    let object: AnyObject?
    let removeObject: AnyObject?
    let addsObserver: Bool
    let removesObserver: Bool
    let addsOnLoad: Bool
    let addsOnAppear: Bool
    let addsOnDisappear: Bool
    let removesOnLoad: Bool
    let removesOnAppear: Bool
    let removesOnDisappear: Bool
    let addObjectIsNil: Bool
    let usesWindow: Bool
    let readsWindow: Bool
    let passesNilToRemove: Bool
    let removesAllObservers: Bool
    let setsAllowRotation: Bool
    let allowRotation: Bool?
    let orientationMask: UIInterfaceOrientationMask?
    let usesAllButUpsideDown: Bool
    let restoresPortrait: Bool
    let treatsNilAsEnabled: Bool
    let observesOrientation: Bool
    let registersSelector: Bool
    let invokesHandler: Bool
    let dismissesChat: Bool
    let changesAutoDismiss: Bool
    let dismissesOnPortrait: Bool
    let dismissesOnLandscape: Bool
    let trimsNotificationName: Bool
    let lowercasesNotificationName: Bool
    let trimsSelector: Bool
    let lowercasesSelector: Bool
    let recordsAnalytics: Bool
    let pageName: String?
    let changesAppearAnalytics: Bool
    let changesKeyboardObserver: Bool
    let changesRefreshTimer: Bool
    let schedulesTimer: Bool
    let invalidatesTimer: Bool
    let readsTradeId: Bool
    let trimsTradeId: Bool
    let readsUserInfo: Bool
    let storesHeight: Bool
    let animates: Bool
    let changesLift: Bool
    let changesHeaderChrome: Bool
    let changesRowHeight: Bool
    let changesCellChrome: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let trimsMessage: Bool
    let usesIdentifiersMatch: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
    let changesComposerFrame: Bool
    let appliesComposerFrame: Bool
    let addsComposerTap: Bool
}

/// Which chat lifecycle method is asking about the composer frame.
/// Only `viewDidLoad` paints the border and adds the dismiss tap.
/// Appear and disappear do not.
enum ChatComposerFramePhase {
    case didLoad
    case willAppear
    case willDisappear
}

/// Composer frame around the chat text field. `viewDidLoad` sets corner
/// radius `15`, a white border at alpha `0.8`, `masksToBounds`, and
/// border width `1.0`, then adds one tap whose action is `endEditing`.
/// That action is not `endEditing:` and not `rotated`. Appear and
/// disappear leave the radius, the border, and the mask nil. Nil is not
/// `0` and is not `false`. They do not add another recognizer.
/// `identifiersMatch(nil, "")` stays true and does not decide this.
/// Do not fold this into `chatOrientationObserver`. That helper keeps
/// `changesComposerFrame` false. The chat scroll is `chatDataScroll`.
/// `changesChatScroll` stays false. This value does not call
/// `endEditing`, does not resign first responder, and does not change
/// rotation.
struct ChatComposerFrame {
    let phaseName: String
    let appliesChrome: Bool
    let appliesOnLoad: Bool
    let appliesOnAppear: Bool
    let appliesOnDisappear: Bool
    let cornerRadius: CGFloat?
    let borderWidth: CGFloat?
    let masksToBounds: Bool?
    let borderRed: CGFloat?
    let borderGreen: CGFloat?
    let borderBlue: CGFloat?
    let borderAlpha: CGFloat?
    let borderColor: UIColor?
    let usesTranslucentWhite: Bool
    let usesOpaqueWhite: Bool
    let usesClearBorder: Bool
    let usesLayerMasksToBounds: Bool
    let usesViewClipsToBounds: Bool
    let stacksRadius: Bool
    let addsTapRecognizer: Bool
    let addsTapOnLoad: Bool
    let addsTapOnAppear: Bool
    let addsTapOnDisappear: Bool
    let tapSelector: Selector
    let recognizerKind: String?
    let numberOfTapsRequired: Int?
    let customizesTapCount: Bool
    let customizesCancelsTouches: Bool
    let usesControllerTarget: Bool
    let usesTextFieldTarget: Bool
    let usesWindowTarget: Bool
    let invokesEndEditing: Bool
    let resignsFirstResponder: Bool
    let usesTextField: Bool
    let readsText: Bool
    let trimsText: Bool
    let trimsSelector: Bool
    let lowercasesSelector: Bool
    let changesKeyboardLift: Bool
    let animates: Bool
    let observesOrientation: Bool
    let changesAllowRotation: Bool
    let removesOrientationObserver: Bool
    let changesOrientationObserver: Bool
    let recordsAnalytics: Bool
    let pageName: String?
    let changesAppearAnalytics: Bool
    let changesKeyboardObserver: Bool
    let changesRefreshTimer: Bool
    let schedulesTimer: Bool
    let invalidatesTimer: Bool
    let readsTradeId: Bool
    let trimsTradeId: Bool
    let readsWindow: Bool
    let readsUserInfo: Bool
    let storesHeight: Bool
    let readsKeyboardHeight: Bool
    let changesHeaderChrome: Bool
    let changesRowHeight: Bool
    let changesCellChrome: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let trimsMessage: Bool
    let usesIdentifiersMatch: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
    let changesBackground: Bool
    let changesChatScroll: Bool
    let scrollsChat: Bool
    let restoresChatOffset: Bool
}

/// Scroll decision for `updateData`. The table always reloads after
/// `chatHourSections` replaces the sections. It scrolls only when the
/// section count changes, the sorted-chat hash changes, or `forze` is
/// true. Load passes `forze: true`, so that path always scrolls. The
/// first offset is the saved content offset with `animated` false. The
/// second is x `0`, y `contentHeight - frameHeight`, with `animated`
/// true. Nil offsets mean this refresh does not scroll. Nil is not `0`.
/// A negative y is kept. `chatComposerFrame` keeps `changesChatScroll`
/// false. This value does not move a table and does not start a timer.
struct ChatDataScroll {
    let scrolls: Bool
    let scrollsBecauseSectionCount: Bool
    let scrollsBecauseHash: Bool
    let scrollsBecauseForze: Bool
    let requiresEveryReason: Bool
    let ignoresShrink: Bool
    let clampsSectionCount: Bool
    let reloadsTable: Bool
    let skipsReload: Bool
    let replacesFromHourSections: Bool
    let groupsHours: Bool
    let readsChat: Bool
    let readsContentOffset: Bool
    let readsContentSize: Bool
    let readsTable: Bool
    let restoresSavedOffset: Bool
    let setsBottomOffset: Bool
    let restoreAnimated: Bool?
    let bottomAnimated: Bool?
    let restoresBeforeBottom: Bool
    let bottomBeforeRestore: Bool
    let savedOffset: CGPoint?
    let savedOffsetX: CGFloat?
    let savedOffsetY: CGFloat?
    let bottomOffset: CGPoint?
    let bottomX: CGFloat?
    let bottomY: CGFloat?
    let usesZeroBottomX: Bool
    let usesSavedXForBottom: Bool
    let usesSavedYForBottom: Bool
    let clampsBottomY: Bool
    let roundsBottomY: Bool
    let stacksScroll: Bool
    let invokesScroll: Bool
    let usesMainQueue: Bool
    let usesBackgroundQueue: Bool
    let changesComposerFrame: Bool
    let appliesComposerFrame: Bool
    let addsComposerTap: Bool
    let observesOrientation: Bool
    let changesAllowRotation: Bool
    let recordsAnalytics: Bool
    let pageName: String?
    let schedulesTimer: Bool
    let invalidatesTimer: Bool
    let readsKeyboardHeight: Bool
    let changesKeyboardLift: Bool
    let changesHeaderChrome: Bool
    let changesRowHeight: Bool
    let changesCellChrome: Bool
    let usesHeaderTitle: Bool
    let trimsMessage: Bool
    let trimsSectionKey: Bool
    let usesIdentifiersMatch: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
    let readsTradeId: Bool
    let trimsTradeId: Bool
    let readsText: Bool
    let invokesEndEditing: Bool
    let readsWindow: Bool
}

/// Scroll apply schedule for `updateData`. `hopsScrollToMain`,
/// `scrollsOnMain`, `restoresOnMain`, and `setsBottomOnMain` follow
/// `chatDataScroll.scrolls`. `reloadsOutsideHop` stays true and
/// `hopsReloadToMain` stays false, including when the hop does not run.
/// `appliesForze` is the hop and the `forze` argument together, so a
/// forwarded `false` is not rewritten to `true`. `hardcodesForze` stays
/// false. Nil offsets mean this refresh does not scroll. Nil is not `0`.
/// A negative bottom y is kept. `60.25` is not rounded.
/// `foldsRefreshIntoScroll` and `readsRefreshApply` stay false. This step
/// does not replace the polled array, filter dates, clear the composer,
/// post, reload trades, dismiss, or read orientation.
struct ChatDataScrollApplySchedule {
    let scrolls: Bool
    let hopsScrollToMain: Bool
    let scrollsOnMain: Bool
    let restoresOnMain: Bool
    let setsBottomOnMain: Bool
    let reloadsOutsideHop: Bool
    let hopsReloadToMain: Bool
    let reloadsOnMain: Bool
    let reloadsTable: Bool
    let skipsReload: Bool
    let scrollsBecauseSectionCount: Bool
    let scrollsBecauseHash: Bool
    let scrollsBecauseForze: Bool
    let requiresEveryReason: Bool
    let ignoresShrink: Bool
    let clampsSectionCount: Bool
    let forze: Bool
    let hardcodesForze: Bool
    let appliesForze: Bool
    let restoreAnimated: Bool?
    let bottomAnimated: Bool?
    let restoresBeforeBottom: Bool
    let bottomBeforeRestore: Bool
    let savedOffset: CGPoint?
    let savedOffsetX: CGFloat?
    let savedOffsetY: CGFloat?
    let bottomOffset: CGPoint?
    let bottomX: CGFloat?
    let bottomY: CGFloat?
    let usesZeroBottomX: Bool
    let usesSavedXForBottom: Bool
    let usesSavedYForBottom: Bool
    let clampsBottomY: Bool
    let roundsBottomY: Bool
    let stacksScroll: Bool
    let invokesScroll: Bool
    let readsTable: Bool
    let usesMainQueue: Bool
    let usesBackgroundQueue: Bool
    let foldsRefreshIntoScroll: Bool
    let readsRefreshApply: Bool
    let replacesChat: Bool
    let replacesFromHourSections: Bool
    let groupsHours: Bool
    let readsChat: Bool
    let filtersDates: Bool
    let clearsTextField: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let dismissesChat: Bool
    let readsOrientation: Bool
    let usesIdentifiersMatch: Bool
    let trimsTradeId: Bool
    let resignsComposer: Bool
    let createsFreshTextField: Bool
    let readsUserInfo: Bool
    let storesHeight: Bool
    let usesChatTextFieldOutlet: Bool
    let schedulesTimer: Bool
    let loadsAvatar: Bool
    let changesComposerFrame: Bool
    let changesChatScroll: Bool
    let pageName: String?
    let invokesEndEditing: Bool
    let readsContentOffset: Bool
    let readsContentSize: Bool
}

/// Avatar load for one chat row. A left URL is present only when chrome
/// applies and the left image shows. A right URL is present only when
/// chrome applies and the right image shows. The URL is
/// `userImageURL` or `""`. Blank and whitespace ids become `""` through
/// `encodedPathSegment`. The stored id is not trimmed. Nil stays nil.
/// `buildsImageURL` is true only when a side loads. `chatCellChrome`
/// keeps its own `buildsImageURL` false. Do not fold this into
/// `chatDataScroll` or the own-message comparison.
struct ChatCellAvatar {
    let loadsLeftImage: Bool
    let loadsRightImage: Bool
    let loadsAnyImage: Bool
    let loadsBothImages: Bool
    let requiresBothSides: Bool
    let skipsEmptyURL: Bool
    let leftImageURL: String?
    let rightImageURL: String?
    let imageUserId: String?
    let encodedUserId: String?
    let staticImageURL: String?
    let usesEmptyFallback: Bool
    let buildsImageURL: Bool
    let usesInstanceUserImageURL: Bool
    let usesStaticUserImageURL: Bool
    let usesEncodedPathSegment: Bool
    let encodesWhenIdle: Bool
    let trimsImageUserId: Bool
    let decodesFirst: Bool
    let lowercasesUserId: Bool
    let stacksImages: Bool
    let usesNoProductThumb: Bool
    let usesProductImageURL: Bool
    let usesThumb: Bool
    let usesIdentifiersMatch: Bool
    let comparesViewer: Bool
    let changesHolderOrigin: Bool
    let changesCellChrome: Bool
    let changesChatScroll: Bool
    let scrollsChat: Bool
    let restoresChatOffset: Bool
    let invokesImageLoad: Bool
    let readsTable: Bool
    let readsContentOffset: Bool
    let invokesEndEditing: Bool
    let schedulesTimer: Bool
    let invalidatesTimer: Bool
    let recordsAnalytics: Bool
    let pageName: String?
    let observesOrientation: Bool
    let changesComposerFrame: Bool
    let readsKeyboardHeight: Bool
    let changesKeyboardLift: Bool
    let dismissesChat: Bool
    let reloadsTrades: Bool
    let posts: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let changesRowHeight: Bool
    let trimsMessage: Bool
    let looksUpPeerNick: Bool
}

/// Cell apply schedule. Text, alignment, colors, image visibility, and
/// holder x are present only when `appliesChrome` is true. A missing
/// comment leaves `messageText`, alignments, colors, hide flags, and
/// `holderOriginX` nil. Avatar URLs follow `chatCellAvatar`: a side
/// loads only when chrome applies and that image shows. An empty URL
/// still loads. `foldsScrollIntoCell` and `readsScrollApply` stay false.
/// Do not fold `chatDataScrollApplySchedule` into this row. Do not
/// dequeue a cell. Do not call `cellForRowAt` from tests.
struct ChatCellApplySchedule {
    let appliesChrome: Bool
    let appliesText: Bool
    let appliesAlignment: Bool
    let appliesColors: Bool
    let appliesImageVisibility: Bool
    let appliesHolderX: Bool
    let appliesOutsideAvatar: Bool
    let loadsAvatarInsideApply: Bool
    let hopsLoadToMain: Bool
    let loadsLeftImage: Bool
    let loadsRightImage: Bool
    let loadsAnyImage: Bool
    let loadsBothImages: Bool
    let requiresBothSides: Bool
    let skipsEmptyURL: Bool
    let isOwnMessage: Bool
    let nameText: String?
    let messageText: String?
    let authorId: String
    let imageUserId: String
    let youLabel: String
    let userNick: String?
    let nameAlignment: NSTextAlignment?
    let messageAlignment: NSTextAlignment?
    let bubbleColor: UIColor?
    let messageColor: UIColor?
    let showsLeftImage: Bool
    let showsRightImage: Bool
    let hidesLeftImage: Bool?
    let hidesRightImage: Bool?
    let holderOriginX: CGFloat?
    let leftImageURL: String?
    let rightImageURL: String?
    let encodedUserId: String?
    let staticImageURL: String?
    let usesEmptyFallback: Bool
    let buildsImageURL: Bool
    let chromeBuildsImageURL: Bool
    let usesInstanceUserImageURL: Bool
    let usesStaticUserImageURL: Bool
    let usesEncodedPathSegment: Bool
    let encodesWhenIdle: Bool
    let trimsImageUserId: Bool
    let trimsMessage: Bool
    let trimsAuthor: Bool
    let trimsNick: Bool
    let trimsYouLabel: Bool
    let looksUpPeerNick: Bool
    let usesIdentifiersMatch: Bool
    let swapsHolderX: Bool
    let stacksHolder: Bool
    let hardcodesHolderX: Bool
    let dequeuesCell: Bool
    let callsCellForRow: Bool
    let readsIndexPath: Bool
    let readsSortedChat: Bool
    let readsCommentLookup: Bool
    let readsTable: Bool
    let foldsScrollIntoCell: Bool
    let readsScrollApply: Bool
    let changesChatScroll: Bool
    let scrollsChat: Bool
    let changesCellChrome: Bool
    let changesRowHeight: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let dismissesChat: Bool
    let posts: Bool
    let reloadsTrades: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
    let schedulesTimer: Bool
    let resignsComposer: Bool
    let createsFreshTextField: Bool
    let readsUserInfo: Bool
    let storesHeight: Bool
    let usesChatTextFieldOutlet: Bool
    let changesComposerFrame: Bool
    let pageName: String?
    let invokesEndEditing: Bool
    let loadsAvatar: Bool
}

/// Tap-to-dismiss for the chat composer. The frame is the down path of
/// `chatKeyboardLift`: origin `(0, 0)`, duration `0.2`, and y `0`.
/// `movementDistance` is still `-keyboardHeight` and is not applied.
/// `resignsComposer` stays true. `liftResignsFirstResponder` and
/// `liftUsesTextField` stay false. The animation argument is a fresh
/// text field, resigned nowhere. Do not fold this into
/// `chatKeyboardLift`, `chatCellAvatar`, or `chatComposerFrame`.
/// `pageName` stays nil. Do not load an avatar.
/// `chatTextFieldDidEndEditing` uses the passed field and does not resign.
/// Do not fold that delegate into this resign.
struct ChatEndEditing {
    let keyboardHeight: CGFloat
    let movementDistance: CGFloat
    let duration: Double
    let frame: CGRect
    let up: Bool
    let animatesDown: Bool
    let offsetsY: Bool
    let animationName: String
    let beginsFromCurrentState: Bool
    let createsFreshTextField: Bool
    let animatesFreshTextField: Bool
    let usesChatTextFieldForAnimation: Bool
    let liftUsesTextField: Bool
    let liftResignsFirstResponder: Bool
    let resignsComposer: Bool
    let resignsFreshTextField: Bool
    let resignsBeforeAnimation: Bool
    let animatesBeforeResign: Bool
    let usesUpDuration: Bool
    let stacksLift: Bool
    let appliesMovement: Bool
    let roundsY: Bool
    let clampsHeight: Bool
    let clampsSize: Bool
    let usesCurrentOrigin: Bool
    let offsetsX: Bool
    let hardcodesKeyboardHeight: Bool
    let hardcodesViewSize: Bool
    let readsKeyboardHeight: Bool
    let readsUserInfo: Bool
    let storesHeight: Bool
    let usesKeyboardLift: Bool
    let changesKeyboardLift: Bool
    let loadsAvatar: Bool
    let buildsImageURL: Bool
    let invokesImageLoad: Bool
    let changesHolderOrigin: Bool
    let changesChatScroll: Bool
    let scrollsChat: Bool
    let restoresChatOffset: Bool
    let changesComposerFrame: Bool
    let addsComposerTap: Bool
    let invokesEndEditing: Bool
    let changesCellChrome: Bool
    let changesHeaderChrome: Bool
    let changesRowHeight: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let trimsMessage: Bool
    let trimsComposer: Bool
    let readsComposerText: Bool
    let clearsComposer: Bool
    let usesIdentifiersMatch: Bool
    let comparesViewer: Bool
    let usesNoProductThumb: Bool
    let schedulesTimer: Bool
    let invalidatesTimer: Bool
    let recordsAnalytics: Bool
    let pageName: String?
    let observesOrientation: Bool
    let readsTable: Bool
    let readsContentOffset: Bool
    let readsWindow: Bool
    let readsTradeId: Bool
    let dismissesChat: Bool
    let reloadsTrades: Bool
    let posts: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
    let looksUpPeerNick: Bool
}

/// `textFieldDidBeginEditing` raises the chat with the text field UIKit
/// passed in. The frame is the up path of `chatKeyboardLift`: origin
/// `(0, 0)` offset by `-keyboardHeight`, duration `0.3`. A height of `0`
/// stays at y `0`. A negative height is not clamped. `usesPassedTextField`
/// stays true. `createsFreshTextField`, `usesChatTextFieldOutlet`,
/// `resignsComposer`, and `resignsPassedTextField` stay false.
/// `chatTextFieldDidEndEditing` stays on the down path. `chatEndEditing`
/// still creates a fresh field and resigns. `keyboardWillShow` still
/// stores the end frame and animates up with the outlet. Do not fold
/// this delegate into those paths. `pageName` stays nil. Do not load an
/// avatar.
struct ChatTextFieldDidBeginEditing {
    let keyboardHeight: CGFloat
    let movementDistance: CGFloat
    let duration: Double
    let frame: CGRect
    let up: Bool
    let animatesUp: Bool
    let animatesDown: Bool
    let offsetsY: Bool
    let animationName: String
    let beginsFromCurrentState: Bool
    let usesPassedTextField: Bool
    let animatesPassedTextField: Bool
    let usesChatTextFieldOutlet: Bool
    let createsFreshTextField: Bool
    let liftUsesTextField: Bool
    let liftResignsFirstResponder: Bool
    let resignsComposer: Bool
    let resignsPassedTextField: Bool
    let resignsFreshTextField: Bool
    let routesThroughEndEditing: Bool
    let routesThroughDidEndEditing: Bool
    let invokesEndEditing: Bool
    let usesUpDuration: Bool
    let usesDownDuration: Bool
    let stacksLift: Bool
    let appliesMovement: Bool
    let roundsY: Bool
    let clampsHeight: Bool
    let clampsSize: Bool
    let usesCurrentOrigin: Bool
    let offsetsX: Bool
    let hardcodesKeyboardHeight: Bool
    let hardcodesViewSize: Bool
    let readsKeyboardHeight: Bool
    let readsUserInfo: Bool
    let storesHeight: Bool
    let usesKeyboardLift: Bool
    let changesKeyboardLift: Bool
    let loadsAvatar: Bool
    let buildsImageURL: Bool
    let invokesImageLoad: Bool
    let changesHolderOrigin: Bool
    let changesChatScroll: Bool
    let scrollsChat: Bool
    let restoresChatOffset: Bool
    let changesComposerFrame: Bool
    let addsComposerTap: Bool
    let changesCellChrome: Bool
    let changesHeaderChrome: Bool
    let changesRowHeight: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let trimsMessage: Bool
    let trimsComposer: Bool
    let readsComposerText: Bool
    let clearsComposer: Bool
    let usesIdentifiersMatch: Bool
    let comparesViewer: Bool
    let usesNoProductThumb: Bool
    let schedulesTimer: Bool
    let invalidatesTimer: Bool
    let recordsAnalytics: Bool
    let pageName: String?
    let observesOrientation: Bool
    let readsTable: Bool
    let readsContentOffset: Bool
    let readsWindow: Bool
    let readsTradeId: Bool
    let dismissesChat: Bool
    let reloadsTrades: Bool
    let posts: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
    let looksUpPeerNick: Bool
}

/// `textFieldDidEndEditing` lowers the chat with the text field UIKit
/// passed in. The frame is the down path of `chatKeyboardLift`: origin
/// `(0, 0)`, duration `0.2`, and y `0`. `movementDistance` is still
/// `-keyboardHeight` and is not applied. `usesPassedTextField` stays
/// true. `createsFreshTextField`, `usesChatTextFieldOutlet`,
/// `resignsComposer`, and `resignsPassedTextField` stay false.
/// `chatEndEditing` still creates a fresh field and resigns. Do not fold
/// this delegate into that resign, into `chatTextFieldDidBeginEditing`, or
/// into `keyboardWillShow`. `up` stays false here. Begin editing stays
/// `up` true and duration `0.3`. `pageName` stays nil. Do not load an avatar.
struct ChatTextFieldDidEndEditing {
    let keyboardHeight: CGFloat
    let movementDistance: CGFloat
    let duration: Double
    let frame: CGRect
    let up: Bool
    let animatesDown: Bool
    let offsetsY: Bool
    let animationName: String
    let beginsFromCurrentState: Bool
    let usesPassedTextField: Bool
    let animatesPassedTextField: Bool
    let usesChatTextFieldOutlet: Bool
    let createsFreshTextField: Bool
    let liftUsesTextField: Bool
    let liftResignsFirstResponder: Bool
    let resignsComposer: Bool
    let resignsPassedTextField: Bool
    let resignsFreshTextField: Bool
    let routesThroughEndEditing: Bool
    let invokesEndEditing: Bool
    let usesUpDuration: Bool
    let stacksLift: Bool
    let appliesMovement: Bool
    let roundsY: Bool
    let clampsHeight: Bool
    let clampsSize: Bool
    let usesCurrentOrigin: Bool
    let offsetsX: Bool
    let hardcodesKeyboardHeight: Bool
    let hardcodesViewSize: Bool
    let readsKeyboardHeight: Bool
    let readsUserInfo: Bool
    let storesHeight: Bool
    let usesKeyboardLift: Bool
    let changesKeyboardLift: Bool
    let loadsAvatar: Bool
    let buildsImageURL: Bool
    let invokesImageLoad: Bool
    let changesHolderOrigin: Bool
    let changesChatScroll: Bool
    let scrollsChat: Bool
    let restoresChatOffset: Bool
    let changesComposerFrame: Bool
    let addsComposerTap: Bool
    let changesCellChrome: Bool
    let changesHeaderChrome: Bool
    let changesRowHeight: Bool
    let groupsHours: Bool
    let usesHeaderTitle: Bool
    let trimsMessage: Bool
    let trimsComposer: Bool
    let readsComposerText: Bool
    let clearsComposer: Bool
    let usesIdentifiersMatch: Bool
    let comparesViewer: Bool
    let usesNoProductThumb: Bool
    let schedulesTimer: Bool
    let invalidatesTimer: Bool
    let recordsAnalytics: Bool
    let pageName: String?
    let observesOrientation: Bool
    let readsTable: Bool
    let readsContentOffset: Bool
    let readsWindow: Bool
    let readsTradeId: Bool
    let dismissesChat: Bool
    let reloadsTrades: Bool
    let posts: Bool
    let filtersDates: Bool
    let replacesChat: Bool
    let unwrapsJSON: Bool
    let looksUpPeerNick: Bool
}

/// Chat rows compared `user_id == userId`. A nil viewer id force-unwrapped on
/// every visible message. Missing and non-string authors stay "" so they still
/// match an empty viewer id. A nil viewer matches nobody, including "".
/// Do not trim.
struct ChatMessageOwnershipPolicy {
    static func authorId(_ authorValue: Any?) -> String {
        return authorValue as? String ?? ""
    }

    static func isOwnMessage(authorId: String?, viewerId: String?) -> Bool {
        return TradeTurnPolicy.idsMatch(authorId, viewerId)
    }
}
