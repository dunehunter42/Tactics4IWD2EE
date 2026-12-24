-- Hosttower Mage: Normal wizard 9 -> Low; HoF wizard 21 -> Medium.
I2TAG_Plans["I2T51HAR"]={
{conditions={{op="gt",class=11,value=14},{op="timer",name="I2TPA_PreBuff"}},timer="I2TPA_PreBuff",seconds=2400,hint=11,defer_hidden=false,_order=0,actions={{op="spell",res="SPWI102"},{op="spell",res="SPWI114"},{op="spell",res="SPWI310"}}},
{conditions={{op="lt",class=11,value=15},{op="timer",name="I2TPA_PreBuff"}},timer="I2TPA_PreBuff",seconds=2400,hint=11,defer_hidden=false,_order=0,actions={{op="spell",res="SPWI102"},{op="spell",res="SPWI114"}}},
}
