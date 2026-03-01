import Foundation

struct ChatStateMapperV2 {
    static func state(for chatId: String, in map: [String: UserChatListState]) -> UserChatListState {
        map[chatId] ?? UserChatListState()
    }
}
