import CoreGraphics

/// 叶位坐标表：归一化到 0...1，原点左上，按“树冠外缘 → 树心”排序。
/// 位置只属于当年的树，与具体日期解耦；所有阶段共用同一张表，换阶段叶子不会跳位。
public enum LeafSlotTable {
    public static let oak: [CGPoint] = [
        CGPoint(x: 0.9867, y: 0.5257), CGPoint(x: 0.9321, y: 0.6403), CGPoint(x: 0.0819, y: 0.6601), CGPoint(x: 0.0507, y: 0.6087), CGPoint(x: 0.1053, y: 0.6877), CGPoint(x: 0.9984, y: 0.4704),
        CGPoint(x: 0.9126, y: 0.664), CGPoint(x: 0.9906, y: 0.498), CGPoint(x: 0.0429, y: 0.585), CGPoint(x: 0.897, y: 0.6798), CGPoint(x: 0.9477, y: 0.6008), CGPoint(x: 0.0078, y: 0.4783),
        CGPoint(x: 0.0741, y: 0.6364), CGPoint(x: 0.0, y: 0.4348), CGPoint(x: 0.1287, y: 0.7075), CGPoint(x: 0.1521, y: 0.7312), CGPoint(x: 0.9672, y: 0.5534), CGPoint(x: 0.9945, y: 0.4466),
        CGPoint(x: 0.0, y: 0.4032), CGPoint(x: 0.0195, y: 0.5059), CGPoint(x: 0.9984, y: 0.4032), CGPoint(x: 0.8658, y: 0.7036), CGPoint(x: 0.1716, y: 0.7391), CGPoint(x: 0.0117, y: 0.4545),
        CGPoint(x: 0.9477, y: 0.5771), CGPoint(x: 0.9243, y: 0.6206), CGPoint(x: 0.9945, y: 0.3794), CGPoint(x: 0.9906, y: 0.4229), CGPoint(x: 0.9711, y: 0.5099), CGPoint(x: 0.9087, y: 0.6403),
        CGPoint(x: 0.9789, y: 0.4783), CGPoint(x: 0.0078, y: 0.3676), CGPoint(x: 0.1014, y: 0.6522), CGPoint(x: 0.8736, y: 0.6838), CGPoint(x: 0.0702, y: 0.6008), CGPoint(x: 0.9906, y: 0.3557),
        CGPoint(x: 0.9594, y: 0.5336), CGPoint(x: 0.1287, y: 0.6838), CGPoint(x: 0.0273, y: 0.4862), CGPoint(x: 0.0468, y: 0.5455), CGPoint(x: 0.8424, y: 0.7115), CGPoint(x: 0.0624, y: 0.5771),
        CGPoint(x: 0.1599, y: 0.7115), CGPoint(x: 0.0858, y: 0.6166), CGPoint(x: 0.039, y: 0.5138), CGPoint(x: 0.0156, y: 0.3874), CGPoint(x: 0.0195, y: 0.4229), CGPoint(x: 0.9243, y: 0.5968),
        CGPoint(x: 0.975, y: 0.4545), CGPoint(x: 0.9828, y: 0.336), CGPoint(x: 0.9438, y: 0.5534), CGPoint(x: 0.8892, y: 0.6482), CGPoint(x: 0.0195, y: 0.3281), CGPoint(x: 0.1989, y: 0.7391),
        CGPoint(x: 0.975, y: 0.2925), CGPoint(x: 0.0312, y: 0.4625), CGPoint(x: 0.975, y: 0.4071), CGPoint(x: 0.8502, y: 0.6877), CGPoint(x: 0.9711, y: 0.4308), CGPoint(x: 0.9009, y: 0.6206),
        CGPoint(x: 0.1248, y: 0.6561), CGPoint(x: 0.9282, y: 0.5692), CGPoint(x: 0.9555, y: 0.4941), CGPoint(x: 0.819, y: 0.7154), CGPoint(x: 0.7956, y: 0.7352), CGPoint(x: 0.8697, y: 0.6601),
        CGPoint(x: 0.1053, y: 0.6245), CGPoint(x: 0.9477, y: 0.5138), CGPoint(x: 0.0273, y: 0.3597), CGPoint(x: 0.1521, y: 0.6838), CGPoint(x: 0.9594, y: 0.4704), CGPoint(x: 0.9711, y: 0.3834),
        CGPoint(x: 0.0312, y: 0.4032), CGPoint(x: 0.0858, y: 0.585), CGPoint(x: 0.1833, y: 0.7115), CGPoint(x: 0.9672, y: 0.3123), CGPoint(x: 0.0351, y: 0.2964), CGPoint(x: 0.0624, y: 0.5296),
        CGPoint(x: 0.936, y: 0.5336), CGPoint(x: 0.0507, y: 0.4941), CGPoint(x: 0.039, y: 0.4427), CGPoint(x: 0.9672, y: 0.3518), CGPoint(x: 0.9594, y: 0.2767), CGPoint(x: 0.0351, y: 0.3794),
        CGPoint(x: 0.0429, y: 0.2727), CGPoint(x: 0.0741, y: 0.5494), CGPoint(x: 0.8814, y: 0.6285), CGPoint(x: 0.9516, y: 0.253), CGPoint(x: 0.0507, y: 0.4704), CGPoint(x: 0.9048, y: 0.585),
        CGPoint(x: 0.039, y: 0.336), CGPoint(x: 0.2301, y: 0.7391), CGPoint(x: 0.1053, y: 0.6008), CGPoint(x: 0.7683, y: 0.7391), CGPoint(x: 0.9594, y: 0.332), CGPoint(x: 0.9204, y: 0.5494),
        CGPoint(x: 0.8268, y: 0.6877), CGPoint(x: 0.9516, y: 0.4466), CGPoint(x: 0.8424, y: 0.668), CGPoint(x: 0.2106, y: 0.7194), CGPoint(x: 0.0468, y: 0.4229), CGPoint(x: 0.1482, y: 0.6561),
        CGPoint(x: 0.9555, y: 0.3992), CGPoint(x: 0.9516, y: 0.4229), CGPoint(x: 0.8619, y: 0.6403), CGPoint(x: 0.7995, y: 0.7075), CGPoint(x: 0.0585, y: 0.249), CGPoint(x: 0.8853, y: 0.6047),
        CGPoint(x: 0.0702, y: 0.5099), CGPoint(x: 0.1287, y: 0.6245), CGPoint(x: 0.9321, y: 0.498), CGPoint(x: 0.1833, y: 0.6877), CGPoint(x: 0.78, y: 0.7194), CGPoint(x: 0.9516, y: 0.3715),
        CGPoint(x: 0.9477, y: 0.3004), CGPoint(x: 0.0507, y: 0.3162), CGPoint(x: 0.0507, y: 0.3953), CGPoint(x: 0.0936, y: 0.5573), CGPoint(x: 0.1677, y: 0.668), CGPoint(x: 0.936, y: 0.4704),
        CGPoint(x: 0.0507, y: 0.3557), CGPoint(x: 0.1053, y: 0.5771), CGPoint(x: 0.9282, y: 0.2253), CGPoint(x: 0.0702, y: 0.4862), CGPoint(x: 0.0858, y: 0.5296), CGPoint(x: 0.0585, y: 0.2925),
        CGPoint(x: 0.9126, y: 0.5296), CGPoint(x: 0.936, y: 0.2688), CGPoint(x: 0.9438, y: 0.3478), CGPoint(x: 0.0741, y: 0.2332), CGPoint(x: 0.2613, y: 0.7391), CGPoint(x: 0.0663, y: 0.4545),
        CGPoint(x: 0.8931, y: 0.5652), CGPoint(x: 0.0663, y: 0.2727), CGPoint(x: 0.9282, y: 0.249), CGPoint(x: 0.9399, y: 0.3202), CGPoint(x: 0.8073, y: 0.6798), CGPoint(x: 0.1248, y: 0.5929),
        CGPoint(x: 0.2457, y: 0.7233), CGPoint(x: 0.2067, y: 0.6917), CGPoint(x: 0.0663, y: 0.4308), CGPoint(x: 0.0624, y: 0.336), CGPoint(x: 0.8229, y: 0.6601), CGPoint(x: 0.0624, y: 0.3755),
        CGPoint(x: 0.9321, y: 0.4308), CGPoint(x: 0.7566, y: 0.7194), CGPoint(x: 0.8541, y: 0.6206), CGPoint(x: 0.936, y: 0.3913), CGPoint(x: 0.9126, y: 0.5059), CGPoint(x: 0.2301, y: 0.7075),
        CGPoint(x: 0.9087, y: 0.2095), CGPoint(x: 0.8658, y: 0.5968), CGPoint(x: 0.9243, y: 0.4506), CGPoint(x: 0.0897, y: 0.502), CGPoint(x: 0.1911, y: 0.668), CGPoint(x: 0.9165, y: 0.4783),
        CGPoint(x: 0.0702, y: 0.4032), CGPoint(x: 0.7722, y: 0.6996), CGPoint(x: 0.1755, y: 0.6482), CGPoint(x: 0.1482, y: 0.6126), CGPoint(x: 0.8931, y: 0.5375), CGPoint(x: 0.9243, y: 0.2885),
        CGPoint(x: 0.8346, y: 0.6324), CGPoint(x: 0.0741, y: 0.3083), CGPoint(x: 0.9282, y: 0.3676), CGPoint(x: 0.0858, y: 0.4704), CGPoint(x: 0.1248, y: 0.5692), CGPoint(x: 0.0858, y: 0.253),
        CGPoint(x: 0.9243, y: 0.4111), CGPoint(x: 0.1014, y: 0.2055), CGPoint(x: 0.1053, y: 0.5217), CGPoint(x: 0.9243, y: 0.336), CGPoint(x: 0.0819, y: 0.2885), CGPoint(x: 0.9048, y: 0.2332),
        CGPoint(x: 0.9204, y: 0.3123), CGPoint(x: 0.0858, y: 0.4466), CGPoint(x: 0.078, y: 0.3518), CGPoint(x: 0.8697, y: 0.5652), CGPoint(x: 0.0975, y: 0.2332), CGPoint(x: 0.8931, y: 0.5138),
        CGPoint(x: 0.8151, y: 0.6403), CGPoint(x: 0.1443, y: 0.585), CGPoint(x: 0.2535, y: 0.7036), CGPoint(x: 0.8853, y: 0.1937), CGPoint(x: 0.0858, y: 0.4229), CGPoint(x: 0.0819, y: 0.3834),
        CGPoint(x: 0.7878, y: 0.668), CGPoint(x: 0.9048, y: 0.2569), CGPoint(x: 0.897, y: 0.4901), CGPoint(x: 0.8424, y: 0.6008), CGPoint(x: 0.9087, y: 0.4348), CGPoint(x: 0.1716, y: 0.6166),
        CGPoint(x: 0.1989, y: 0.6482), CGPoint(x: 0.8892, y: 0.2174), CGPoint(x: 0.1053, y: 0.4862), CGPoint(x: 0.9126, y: 0.3913), CGPoint(x: 0.7527, y: 0.6917), CGPoint(x: 0.9009, y: 0.4545),
        CGPoint(x: 0.1209, y: 0.1976), CGPoint(x: 0.9048, y: 0.2964), CGPoint(x: 0.1638, y: 0.5968), CGPoint(x: 0.8736, y: 0.5296), CGPoint(x: 0.9087, y: 0.3518), CGPoint(x: 0.0936, y: 0.3162),
        CGPoint(x: 0.8229, y: 0.6126), CGPoint(x: 0.1443, y: 0.5613), CGPoint(x: 0.1911, y: 0.6285), CGPoint(x: 0.1053, y: 0.2609), CGPoint(x: 0.7644, y: 0.6719), CGPoint(x: 0.1053, y: 0.4545),
        CGPoint(x: 0.1209, y: 0.5059), CGPoint(x: 0.0975, y: 0.4032), CGPoint(x: 0.9009, y: 0.415), CGPoint(x: 0.1209, y: 0.2213), CGPoint(x: 0.0975, y: 0.3399), CGPoint(x: 0.9009, y: 0.3241),
        CGPoint(x: 0.8853, y: 0.2451), CGPoint(x: 0.1053, y: 0.2846), CGPoint(x: 0.8931, y: 0.2767), CGPoint(x: 0.8775, y: 0.498), CGPoint(x: 0.8463, y: 0.5652), CGPoint(x: 0.9009, y: 0.3715),
        CGPoint(x: 0.1053, y: 0.4308), CGPoint(x: 0.2613, y: 0.6838), CGPoint(x: 0.1014, y: 0.3715), CGPoint(x: 0.1404, y: 0.1858), CGPoint(x: 0.8658, y: 0.2016), CGPoint(x: 0.8034, y: 0.6206),
        CGPoint(x: 0.1365, y: 0.5217), CGPoint(x: 0.8541, y: 0.5375), CGPoint(x: 0.2184, y: 0.6403), CGPoint(x: 0.8814, y: 0.4625), CGPoint(x: 0.1209, y: 0.4704), CGPoint(x: 0.1677, y: 0.5731),
        CGPoint(x: 0.8853, y: 0.4387), CGPoint(x: 0.7371, y: 0.6759), CGPoint(x: 0.8892, y: 0.3953), CGPoint(x: 0.1131, y: 0.3043), CGPoint(x: 0.8658, y: 0.2253), CGPoint(x: 0.1404, y: 0.2095),
        CGPoint(x: 0.8814, y: 0.2964), CGPoint(x: 0.1599, y: 0.5455), CGPoint(x: 0.858, y: 0.5059), CGPoint(x: 0.8853, y: 0.3439), CGPoint(x: 0.8736, y: 0.2648), CGPoint(x: 0.8424, y: 0.1818),
        CGPoint(x: 0.1248, y: 0.4466), CGPoint(x: 0.1404, y: 0.498), CGPoint(x: 0.117, y: 0.3281), CGPoint(x: 0.1248, y: 0.2767), CGPoint(x: 0.1365, y: 0.2372), CGPoint(x: 0.117, y: 0.3518),
        CGPoint(x: 0.1209, y: 0.415), CGPoint(x: 0.5811, y: 0.7391), CGPoint(x: 0.8775, y: 0.419), CGPoint(x: 0.2457, y: 0.6482), CGPoint(x: 0.8346, y: 0.5455), CGPoint(x: 0.1638, y: 0.1779),
        CGPoint(x: 0.8229, y: 0.5652), CGPoint(x: 0.2808, y: 0.6759), CGPoint(x: 0.8775, y: 0.3202), CGPoint(x: 0.4368, y: 0.7391), CGPoint(x: 0.5577, y: 0.7391), CGPoint(x: 0.8619, y: 0.4704),
        CGPoint(x: 0.7839, y: 0.6126), CGPoint(x: 0.8775, y: 0.3676), CGPoint(x: 0.4602, y: 0.7391), CGPoint(x: 0.1911, y: 0.5771), CGPoint(x: 0.1248, y: 0.3794), CGPoint(x: 0.1599, y: 0.5217),
        CGPoint(x: 0.5343, y: 0.7391), CGPoint(x: 0.2652, y: 0.6561), CGPoint(x: 0.8424, y: 0.2055), CGPoint(x: 0.4836, y: 0.7391), CGPoint(x: 0.1599, y: 0.2016), CGPoint(x: 0.5109, y: 0.7391),
        CGPoint(x: 0.1794, y: 0.5534), CGPoint(x: 0.1326, y: 0.2964), CGPoint(x: 0.1404, y: 0.2609), CGPoint(x: 0.234, y: 0.6245), CGPoint(x: 0.7176, y: 0.664), CGPoint(x: 0.1443, y: 0.4625),
        CGPoint(x: 0.8619, y: 0.2846), CGPoint(x: 0.8463, y: 0.4862), CGPoint(x: 0.5967, y: 0.7194), CGPoint(x: 0.1404, y: 0.4308), CGPoint(x: 0.8424, y: 0.2292), CGPoint(x: 0.1365, y: 0.3202),
        CGPoint(x: 0.858, y: 0.4348), CGPoint(x: 0.1365, y: 0.3992), CGPoint(x: 0.2223, y: 0.6008), CGPoint(x: 0.1599, y: 0.2253), CGPoint(x: 0.8502, y: 0.2569), CGPoint(x: 0.819, y: 0.1818),
        CGPoint(x: 0.1365, y: 0.3439), CGPoint(x: 0.4212, y: 0.7194), CGPoint(x: 0.7956, y: 0.5731), CGPoint(x: 0.8619, y: 0.336), CGPoint(x: 0.1872, y: 0.1739), CGPoint(x: 0.5733, y: 0.7194),
        CGPoint(x: 0.1794, y: 0.5296), CGPoint(x: 0.858, y: 0.3083), CGPoint(x: 0.858, y: 0.4111), CGPoint(x: 0.2886, y: 0.6561), CGPoint(x: 0.1794, y: 0.1937), CGPoint(x: 0.7254, y: 0.6443),
        CGPoint(x: 0.2145, y: 0.581), CGPoint(x: 0.7761, y: 0.5929), CGPoint(x: 0.4446, y: 0.7194), CGPoint(x: 0.858, y: 0.3755), CGPoint(x: 0.5499, y: 0.7194), CGPoint(x: 0.7605, y: 0.6087),
        CGPoint(x: 0.6942, y: 0.664), CGPoint(x: 0.1599, y: 0.249), CGPoint(x: 0.6123, y: 0.7036), CGPoint(x: 0.3081, y: 0.664), CGPoint(x: 0.468, y: 0.7194), CGPoint(x: 0.1443, y: 0.3715),
        CGPoint(x: 0.5265, y: 0.7194), CGPoint(x: 0.741, y: 0.6245), CGPoint(x: 0.4914, y: 0.7194), CGPoint(x: 0.8229, y: 0.2134), CGPoint(x: 0.156, y: 0.2767), CGPoint(x: 0.3783, y: 0.0237),
        CGPoint(x: 0.1638, y: 0.4704), CGPoint(x: 0.819, y: 0.5138), CGPoint(x: 0.7995, y: 0.5494), CGPoint(x: 0.1521, y: 0.3043), CGPoint(x: 0.8424, y: 0.2767), CGPoint(x: 0.6708, y: 0.6719),
        CGPoint(x: 0.4056, y: 0.7036), CGPoint(x: 0.1599, y: 0.4466), CGPoint(x: 0.6006, y: 0.0198), CGPoint(x: 0.8502, y: 0.3557), CGPoint(x: 0.1794, y: 0.2174), CGPoint(x: 0.4017, y: 0.0198),
        CGPoint(x: 0.6201, y: 0.0277), CGPoint(x: 0.8307, y: 0.249), CGPoint(x: 0.8385, y: 0.4427), CGPoint(x: 0.1833, y: 0.5059), CGPoint(x: 0.8229, y: 0.4901), CGPoint(x: 0.6435, y: 0.6798),
        CGPoint(x: 0.5889, y: 0.6996), CGPoint(x: 0.3354, y: 0.0514), CGPoint(x: 0.6396, y: 0.0395), CGPoint(x: 0.3354, y: 0.668), CGPoint(x: 0.8424, y: 0.3241), CGPoint(x: 0.2028, y: 0.5336),
        CGPoint(x: 0.3588, y: 0.0435), CGPoint(x: 0.2106, y: 0.1739), CGPoint(x: 0.429, y: 0.6996), CGPoint(x: 0.4329, y: 0.0198), CGPoint(x: 0.2184, y: 0.5573), CGPoint(x: 0.5655, y: 0.0198),
        CGPoint(x: 0.1599, y: 0.3241), CGPoint(x: 0.6201, y: 0.6838), CGPoint(x: 0.8385, y: 0.4032), CGPoint(x: 0.1599, y: 0.3874), CGPoint(x: 0.6747, y: 0.0632), CGPoint(x: 0.3198, y: 0.0672),
        CGPoint(x: 0.1599, y: 0.3478), CGPoint(x: 0.8034, y: 0.2055), CGPoint(x: 0.2028, y: 0.1937), CGPoint(x: 0.5109, y: 0.7036), CGPoint(x: 0.8151, y: 0.2332)
    ]

    public static func points(for species: String) -> [CGPoint] {
        // M1 只做 Oak；其他树种先回落到 Oak 的叶位，等各自骨架出稿再补。
        oak
    }
}
