/* license: https://mit-license.org
 *
 *  DIM-SDK : Decentralized Instant Messaging Software Development Kit
 *
 *                               Written in 2026 by Moky <albert.moky@gmail.com>
 *
 * =============================================================================
 * The MIT License (MIT)
 *
 * Copyright (c) 2026 Albert Moky
 *
 * Permission is hereby granted, free of charge, to any person obtaining a copy
 * of this software and associated documentation files (the "Software"), to deal
 * in the Software without restriction, including without limitation the rights
 * to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
 * copies of the Software, and to permit persons to whom the Software is
 * furnished to do so, subject to the following conditions:
 *
 * The above copyright notice and this permission notice shall be included in all
 * copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
 * IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
 * FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
 * AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
 * LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
 * OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
 * SOFTWARE.
 * =============================================================================
 */
import 'package:dimsdk/dimsdk.dart';

import '../../../common/protocol/app.dart';
import '../../../common/protocol/chats.dart';

import 'handler.dart';


///  Handler for "chat.dim.messenger:chat_history"
///  ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
///  Sync messages to the other terminals of the same account.
///
///  The inner message will be re-processed via the normal receiving
///  pipeline (messenger.processInstantMessage), so that:
///  1. actions in customized contents & commands will be executed;
///  2. the message will be saved by the app-level processor hook,
///     which must filter content types & dedup by (chat, sender, sn).
class ChatHistoryHandler extends BaseCustomizedContentHandler {

  @override
  Future<List<Content>> handleAction(CustomizedContent content, ReliableMessage rMsg, Messenger messenger) async {
    String act = content.action;
    if (act == SyncChatContent.ACT_SYNC) {
      InstantMessage? iMsg = InstantMessage.parse(content['message']);
      if (iMsg != null) {
        await processInstantMessage(iMsg, rMsg, messenger);
      } else {
        assert(false, 'sync message error: ${rMsg.sender}, $content');
      }
    }
    // no need to response this action
    return [];
  }

  // protected
  Future<List<InstantMessage>> processInstantMessage(InstantMessage iMsg, ReliableMessage rMsg, Messenger messenger) async {
    String? fromWhere = iMsg.getString('from');
    if (fromWhere == null) {
      fromWhere = rMsg.getString('from');
      if (fromWhere != null) {
        iMsg['from'] = fromWhere;
      }
      assert(fromWhere != null, 'sync message error: ${rMsg.sender}, $iMsg');
    }
    // check sender to prevent forged message injection
    if (!iMsg.sender.isSameAs(rMsg.sender)) {
      assert(false, 'sync message sender error: ${rMsg.sender}, $iMsg');
      return [];
    }
    // re-process the inner message with the normal pipeline:
    // actions in customized contents & commands will be executed,
    // and the message will be saved by the app-level processor hook;
    // responses (if any) are already sent out by the processors,
    // so just drop them here
    return await messenger.processInstantMessage(iMsg, rMsg);
  }

}
