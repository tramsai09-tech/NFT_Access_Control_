module ramsai_adress::NFTAccessControl {
    use aptos_framework::signer;
    use aptos_framework::timestamp;
    use std::string::{Self, String};
    
   
    struct AccessNFT has store, key {
        token_id: u64,          
        access_level: u8,      
        expiry_time: u64,       
        holder: address,         
    }
    
   
    struct NFTRegistry has key {
        next_token_id: u64,      
        total_nfts: u64,         
    }
    
    
    const E_NOT_AUTHORIZED: u64 = 1;
    const E_NFT_EXPIRED: u64 = 2;
    const E_INSUFFICIENT_ACCESS: u64 = 3;
    const E_REGISTRY_NOT_FOUND: u64 = 4;
    
   
    public fun mint_access_nft(
        owner: &signer, 
        recipient: address, 
        access_level: u8, 
        duration_hours: u64
    ) acquires NFTRegistry {
        let owner_addr = signer::address_of(owner);
        
       
        if (!exists<NFTRegistry>(owner_addr)) {
            move_to(owner, NFTRegistry {
                next_token_id: 1,
                total_nfts: 0,
            });
        };
        
        let registry = borrow_global_mut<NFTRegistry>(owner_addr);
        let current_time = timestamp::now_seconds();
        let expiry_time = current_time + (duration_hours * 3600);
        
        
        let access_nft = AccessNFT {
            token_id: registry.next_token_id,
            access_level,
            expiry_time,
            holder: recipient,
        };
        
        registry.next_token_id = registry.next_token_id + 1;
        registry.total_nfts = registry.total_nfts + 1;
        
        move_to(owner, access_nft);
    }
    
    public fun execute_restricted_action(
        user: &signer, 
        nft_owner: address, 
        required_access_level: u8
    ): bool acquires AccessNFT {
        let user_addr = signer::address_of(user);
        
        assert!(exists<AccessNFT>(nft_owner), E_NOT_AUTHORIZED);
        
        let nft = borrow_global<AccessNFT>(nft_owner);
        let current_time = timestamp::now_seconds();
        
        assert!(nft.holder == user_addr, E_NOT_AUTHORIZED);
        
        assert!(current_time <= nft.expiry_time, E_NFT_EXPIRED);
        
        assert!(nft.access_level >= required_access_level, E_INSUFFICIENT_ACCESS);
        
        true
    }
}
