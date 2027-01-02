#include <algorithm>
#include <array>
#include <atomic>
#include <ranges>
#include <source_location>
#include <span>
#include <stop_token>
#include <thread>
#include <vector>

int main() {
  const auto callSite = std::source_location::current();
  if (callSite.line() == 0U || callSite.file_name()[0] == '\\0') return 4;

  std::array<int, 5> values{{5, 1, 4, 2, 3}};
  std::span<int> view{values};
  std::ranges::sort(view);
  if (!std::ranges::equal(view, std::array<int, 5>{{1, 2, 3, 4, 5}})) {
    return 1;
  }

  const auto evens = view | std::views::filter([](int value) {
    return value % 2 == 0;
  });
  if (std::ranges::distance(evens) != 2) return 2;

  std::atomic<bool> workerStarted{false};
  std::jthread worker([&workerStarted](std::stop_token stopToken) {
    workerStarted.store(true, std::memory_order_release);
    while (!stopToken.stop_requested()) {
      std::this_thread::yield();
    }
  });
  worker.request_stop();
  worker.join();

  return workerStarted.load(std::memory_order_acquire) ? 0 : 3;
}
