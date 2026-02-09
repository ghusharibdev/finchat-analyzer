const conversationStore = new Map();

export const getHistory = async (conversationId) => {
  return conversationStore.get(conversationId) || [];
};

export const saveHistory = async (conversationId, messages) => {
  // Keep only last 3 messages to simulate Redis TTL behavior
  const limitedMessages = messages.slice(-3);
  conversationStore.set(conversationId, limitedMessages);
};