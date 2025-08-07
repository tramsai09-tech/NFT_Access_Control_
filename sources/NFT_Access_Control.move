module ramsai_adress::NFTAccessControl {
    use aptos_framework::signer;
    use aptos_framework::timestamp;
    use std::string::{Self, String};
    
    /// Struct representing an NFT that grants access permissions
    struct AccessNFT has store, key {
        token_id: u64,           // Unique identifier for the NFT
        access_level: u8,        // Access level (1-5, higher = more permissions)
        expiry_time: u64,        // When the access expires (timestamp)
        holder: address,         // Current holder of the NFT
    }
    
    /// Struct to track contract's NFT registry
    struct NFTRegistry has key {
        next_token_id: u64,      // Counter for generating unique token IDs
        total_nfts: u64,         // Total NFTs minted
    }
    
    /// Error codes
    const E_NOT_AUTHORIZED: u64 = 1;
    const E_NFT_EXPIRED: u64 = 2;
    const E_INSUFFICIENT_ACCESS: u64 = 3;
    const E_REGISTRY_NOT_FOUND: u64 = 4;
    
    /// Function 1: Mint a new access NFT with specified permissions
    public fun mint_access_nft(
        owner: &signer, 
        recipient: address, 
        access_level: u8, 
        duration_hours: u64
    ) acquires NFTRegistry {
        let owner_addr = signer::address_of(owner);
        
        // Initialize registry if it doesn't exist
        if (!exists<NFTRegistry>(owner_addr)) {
            move_to(owner, NFTRegistry {
                next_token_id: 1,
                total_nfts: 0,
            });
        };
        
        let registry = borrow_global_mut<NFTRegistry>(owner_addr);
        let current_time = timestamp::now_seconds();
        let expiry_time = current_time + (duration_hours * 3600);
        
        // Create the access NFT
        let access_nft = AccessNFT {
            token_id: registry.next_token_id,
            access_level,
            expiry_time,
            holder: recipient,
        };
        
        // Update registry counters
        registry.next_token_id = registry.next_token_id + 1;
        registry.total_nfts = registry.total_nfts + 1;
        
        // Move NFT to recipient
        move_to(owner, access_nft);
    }
    
    /// Function 2: Verify access and execute restricted function
    public fun execute_restricted_action(
        user: &signer, 
        nft_owner: address, 
        required_access_level: u8
    ): bool acquires AccessNFT {
        let user_addr = signer::address_of(user);
        
        // Check if user has an access NFT
        assert!(exists<AccessNFT>(nft_owner), E_NOT_AUTHORIZED);
        
        let nft = borrow_global<AccessNFT>(nft_owner);
        let current_time = timestamp::now_seconds();
        
        // Verify NFT belongs to user
        assert!(nft.holder == user_addr, E_NOT_AUTHORIZED);
        
        // Check if NFT is not expired
        assert!(current_time <= nft.expiry_time, E_NFT_EXPIRED);
        
        // Check if access level is sufficient
        assert!(nft.access_level >= required_access_level, E_INSUFFICIENT_ACCESS);
        
        // Access granted - return true for successful execution
        true
    }
}