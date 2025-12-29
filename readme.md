# OAKit

OAKit 是一個為 Swift 開發者設計的高效工具箱，涵蓋了從 UI 佈局、異步網路請求、本地資料庫到硬體定位的完整解決方案。所有模組皆針對 **Swift Concurrency (Modern Async/Await)** 與 **執行緒安全** 進行優化。

## 核心特性

* 🚀 **宣告式佈局** : 簡潔的 DSL 語法，告別繁瑣的 Auto Layout 程式碼。
* 🔒 **安全併發** : 核心模組如 Storage 與 SQLite 使用 actor 確保多執行緒安全。
* 📡 **現代網路** : 支援 Async/Await 與 Multipart 表單上傳，整合強大的 JSON 解碼。
* 🗺 **異步流定位** : 透過 AsyncStream 實作響應式定位更新。
* 🎨 **高效 UI** : 內建具備動畫效果的 HUD、可自訂的 Circular Progress 與 Button 組件。

## 安裝方式

**Swift Package Manager (SPM)**

在 Xcode 中，選擇 `File` > `Add Packages...` 並輸入以下 URL：

```
https://github.com/oawu/OAKit.git
```

## 快速上手

**1. 宣告式佈局 (OA.Layout)**

使用語義化的 DSL 快速設定視圖約束：

``` swift
view.add(to: parentView) {
    $0.top(20).equal(to: .superSafeArea)
    $0.centerX()
    $0.size(width: 200, height: 100)
}
```

**2. 異步網路請求 (OA.Http)**

支援強型別 Model 的直接發送與解碼：

``` swift
struct User: Decodable, Sendable {
  let name: String
}
Task {
    do {
        let user: User = try await OA.Http.Request()
            .url("https://api.example.com/profile")
            .method(.get)
            .send()
        print("使用者名稱: \(user.name)")
    } catch {
        print("請求失敗: \(error)")
    }
}
```

**3. 執行緒安全資料庫 (OA.SQLite)**

基於 Actor 的 SQLite 封裝，支援讀寫分離與自動 WAL 模式：

``` swift
Task {
    let cmd = OA.SQLite.Cmd(sql: "INSERT INTO User (name) VALUES (?);", values: [.str("OA")])
    let success: Bool = try await OA.SQLite.Shared.execute(cmd: cmd)
}
```

**4. 現代定位更新 (OA.Location)**

利用 `AsyncStream` 監聽位置更新，不再需要處理複雜的 Delegate：

``` swift
Task {
    for await locations in await OA.Location.Shared.locationUpdates() {
        if let location = locations.first {
            print("經緯度: \(location.coordinate.latitude), \(location.coordinate.longitude)")
        }
    }
}
```

**5. 全域 HUD 控制**

支援帶有進度條與動畫圖示的浮層：

``` swift
// 顯示讀取中
OA.HUD.show(title: "上傳中...", icon: .loading)

// 更新進度
OA.HUD.progress = 0.5

// 完成後隱藏
OA.HUD.show(icon: .done, title: "完成")
OA.HUD.hide(delay: 1.5)
```

**其他工具**
* **OA.Storage** : 支援過期時間 (TTL) 的本地快取系統。
* **OA.Timer** : 取代傳統 Timer，支援基於 Key 的延遲 (setTimeout) 與循環 (setInterval) 管理。
* **OA.Helper** : 包含人性化時間轉換 (timeago) 與對象標識符生成。

## 系統要求
* **iOS** : 13.0+ (部分功能支援 iOS 14.0+)
* **Swift** : 5.9+
* **Xcode** : 15.0+

## 授權

OAKit 授權採用 [姓名標示-非商業性 2.0 台灣 (CC BY-NC 2.0 TW) 授權](https://creativecommons.org/licenses/by-nc/2.0/tw/) ，詳見 [http://creativecommons.org/licenses/by-nc/2.0/tw/](https://creativecommons.org/licenses/by-nc/2.0/tw/)